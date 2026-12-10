import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/domain/entities/category.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_returnable.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product_with_packagings.dart';
import 'package:licoreria_system/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/save_product_usecase.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/set_packaging_active_usecase.dart';

part 'product_form_bloc.freezed.dart';
part 'product_form_event.dart';
part 'product_form_state.dart';

/// The full product editor. **Editing only** — creation is quick add's job
/// alone (2026-08-16 decision, see `QuickAddBloc`). This is where the fields
/// quick add defaults get filled in for real: `reorderLevel`, `isReturnable`,
/// a second packaging, returnable links.
///
/// The draft (packagings, returnable links, every product field) lives in
/// memory and **nothing persists until [ProductFormSubmitted]** — the
/// shopkeeper's own decision: cancelling a half-edited product must not leave
/// orphaned packagings in the database. `SaveProductUseCase.call` is the one
/// transaction that commits it all.
///
/// The one exception, and why it is one: a **stored** packaging's active flag.
/// When the packaging dialog comes back with that flag changed,
/// [ProductFormPackagingSaved] calls the repository **immediately**, the same
/// as deactivating the product itself from the catalog — reversible,
/// single-field, and it needs INV-01's live promotion query, which only the
/// repository can run against what is actually in the database right now.
/// The dialog's other fields still wait for [ProductFormSubmitted]. A
/// packaging that exists only in the draft has no row to toggle, so its flag
/// is drafted like any other field.
///
/// **The BLoC does not predict the promotion locally** — an earlier version
/// did, duplicating the rule, corrected 2026-08-16. The draft picks up what
/// the datasource decided from the next `watchCatalog` emission, reconciled
/// in `_onCatalogUpdated`: the active flags always, the default only when
/// the server moved it and she has not picked one of her own (PR #3 review
/// B2 — reconciling every default lost a choice made in the same dialog).
///
/// One event decides both halves, so a dialog result reaches the draft and
/// the repository in one known order that `bloc_test` can see (PR #3 review
/// S2); the page only forwards the result.
@injectable
class ProductFormBloc extends Bloc<ProductFormEvent, ProductFormState> {
  ProductFormBloc(this._repository, this._saveProduct, this._setPackagingActive)
    : super(const ProductFormState.loading()) {
    on<ProductFormOpened>(_onOpened);
    on<ProductFormCatalogUpdated>(_onCatalogUpdated);
    on<ProductFormCategoriesUpdated>(_onCategoriesUpdated);
    on<ProductFormNameChanged>(_onNameChanged);
    on<ProductFormCategorySelected>(_onCategorySelected);
    on<ProductFormReorderLevelChanged>(_onReorderLevelChanged);
    on<ProductFormReturnableToggled>(_onReturnableToggled);
    on<ProductFormChillableToggled>(_onChillableToggled);
    on<ProductFormPackagingSaved>(_onPackagingSaved);
    on<ProductFormSubmitted>(_onSubmitted);
    on<ProductFormUnlinkConfirmed>(_onUnlinkConfirmed);
    on<ProductFormUnlinkDeclined>(_onUnlinkDeclined);
    on<ProductFormRetryRequested>(_onRetryRequested);
  }

  final CatalogRepository _repository;
  final SaveProductUseCase _saveProduct;
  final SetPackagingActiveUseCase _setPackagingActive;

  StreamSubscription<List<ProductWithPackagings>>? _catalogSubscription;
  StreamSubscription<List<Category>>? _categoriesSubscription;
  String? _productId;
  bool _seeded = false;
  List<Category> _latestCategories = const [];
  Map<String, List<PackagingReturnable>> _storedLinks = const {};

  /// The packagings the database has for this product, as of the last
  /// catalog emission: the ones whose active flag the repository can change.
  Set<String> _storedPackagingIds = const {};

  /// The database's default packaging as of the last catalog emission, so a
  /// new emission can tell whether the server moved it.
  String? _storedDefaultId;

  Future<void> _onOpened(
    ProductFormOpened event,
    Emitter<ProductFormState> emit,
  ) => _load(event.productId, emit);

  /// The same load as opening, from the top — never a fallback to an empty
  /// draft, which is the data loss `ProductFormFailure` exists to prevent.
  Future<void> _onRetryRequested(
    ProductFormRetryRequested event,
    Emitter<ProductFormState> emit,
  ) async {
    final productId = _productId;
    if (state is! ProductFormFailure || productId == null) return;
    emit(const ProductFormState.loading());
    await _load(productId, emit);
  }

  Future<void> _load(String productId, Emitter<ProductFormState> emit) async {
    _seeded = false;
    _productId = productId;
    _latestCategories = const [];

    // The stored links load **before** the draft can be seeded. `saveProduct`
    // replaces the links of every packaging in the map it receives, so a draft
    // seeded with none deleted the real ones the moment she re-saved a
    // packaging just to change its price (PR #1 review, 2026-12-08). If they
    // cannot be read, the form does not open at all rather than open unsafe.
    final links = await _repository.findReturnableLinks(productId);
    switch (links) {
      case Success(:final data):
        _storedLinks = data;
      case Error(:final error):
        emit(ProductFormState.failure(message: error.message));
        return;
    }

    await _catalogSubscription?.cancel();
    _catalogSubscription = _repository.watchCatalog().listen(
      (products) => add(ProductFormEvent.catalogUpdated(products)),
    );

    await _categoriesSubscription?.cancel();
    _categoriesSubscription = _repository.watchCategories().listen(
      (categories) => add(ProductFormEvent.categoriesUpdated(categories)),
    );
  }

  void _onCategoriesUpdated(
    ProductFormCategoriesUpdated event,
    Emitter<ProductFormState> emit,
  ) {
    _latestCategories = event.categories;
    final current = state;
    if (current is ProductFormReady) {
      emit(current.copyWith(categories: event.categories));
    }
  }

  void _onCatalogUpdated(
    ProductFormCatalogUpdated event,
    Emitter<ProductFormState> emit,
  ) {
    final returnableProducts = [
      for (final entry in event.products)
        if (entry.product.isReturnable) entry.product,
    ];

    final current = state;

    if (!_seeded) {
      final match = event.products
          .where((entry) => entry.product.id == _productId)
          .toList();
      if (match.isEmpty) return;
      _seeded = true;
      _remember(match.single.packagings);
      emit(
        ProductFormState.ready(
          product: match.single.product,
          packagings: match.single.packagings,
          returnableLinksByPackagingId: _storedLinks,
          returnableProducts: returnableProducts,
          categories: _latestCategories,
        ),
      );
      return;
    }

    if (current is! ProductFormReady) return;
    // Only what an immediate action can change is reconciled from the
    // stream; everything else stays what the draft has, so an unsaved edit is
    // never clobbered by an unrelated write elsewhere. The active flags are
    // the repository's alone, so they are always taken. The default is
    // drafted too, so it is taken only when the server moved it (INV-01's
    // promotion) and she has not picked one of her own (PR #3 review B2).
    final fresh = event.products
        .where((entry) => entry.product.id == current.product.id)
        .toList();
    if (fresh.isEmpty) return;
    final freshById = {for (final p in fresh.single.packagings) p.id: p};
    final previousDefaultId = _storedDefaultId;
    _remember(fresh.single.packagings);

    final withServerFlags = [
      for (final packaging in current.packagings)
        if (freshById[packaging.id] case final serverPackaging?)
          packaging.copyWith(isActive: serverPackaging.isActive)
        else
          packaging,
    ];

    emit(
      current.copyWith(
        returnableProducts: returnableProducts,
        packagings: _reconcileDefault(
          withServerFlags,
          previousDefaultId: previousDefaultId,
        ),
      ),
    );
  }

  void _remember(List<Packaging> stored) {
    _storedPackagingIds = {for (final p in stored) p.id};
    _storedDefaultId = stored
        .where((p) => p.isActive && p.isDefault)
        .firstOrNull
        ?.id;
  }

  /// Keeps her default when it is still a choice the draft can save, and
  /// otherwise takes the server's.
  ///
  /// Hers wins when the server has not moved its default since
  /// [previousDefaultId], or when she picked a different one herself: either
  /// way, the server is not reporting a decision she has not seen. It loses
  /// when it is no longer active — INV-01 needs an active default — or when
  /// there is none, which is what deactivating the default leaves behind
  /// until the repository promotes a sibling.
  List<Packaging> _reconcileDefault(
    List<Packaging> draft, {
    required String? previousDefaultId,
  }) {
    final draftDefault = draft
        .where((p) => p.isActive && p.isDefault)
        .firstOrNull;
    final serverMoved = _storedDefaultId != previousDefaultId;
    final pickedHerself =
        draftDefault != null && draftDefault.id != previousDefaultId;
    if (draftDefault != null && (!serverMoved || pickedHerself)) return draft;

    final serverDefaultId = _storedDefaultId;
    return [
      for (final packaging in draft)
        packaging.copyWith(isDefault: packaging.id == serverDefaultId),
    ];
  }

  void _onNameChanged(
    ProductFormNameChanged event,
    Emitter<ProductFormState> emit,
  ) => _update(
    emit,
    (r) => r.copyWith(product: r.product.copyWith(name: event.name)),
  );

  void _onCategorySelected(
    ProductFormCategorySelected event,
    Emitter<ProductFormState> emit,
  ) => _update(
    emit,
    (r) =>
        r.copyWith(product: r.product.copyWith(categoryId: event.categoryId)),
  );

  void _onReorderLevelChanged(
    ProductFormReorderLevelChanged event,
    Emitter<ProductFormState> emit,
  ) => _update(
    emit,
    (r) => r.copyWith(
      product: r.product.copyWith(reorderLevel: event.reorderLevel),
    ),
  );

  void _onReturnableToggled(
    ProductFormReturnableToggled event,
    Emitter<ProductFormState> emit,
  ) => _update(
    emit,
    (r) => r.copyWith(
      product: r.product.copyWith(isReturnable: event.isReturnable),
    ),
  );

  void _onChillableToggled(
    ProductFormChillableToggled event,
    Emitter<ProductFormState> emit,
  ) => _update(
    emit,
    (r) =>
        r.copyWith(product: r.product.copyWith(isChillable: event.isChillable)),
  );

  /// Adds a new draft packaging or replaces an existing one by `id` — the
  /// packaging dialog's result, whichever it was.
  ///
  /// Everything but a stored packaging's active flag goes into the draft and
  /// waits for [ProductFormSubmitted]. That flag goes to the repository now,
  /// and the draft keeps the old value until the stream reports the new one,
  /// so a rejected change never shows as applied (see the class doc).
  Future<void> _onPackagingSaved(
    ProductFormPackagingSaved event,
    Emitter<ProductFormState> emit,
  ) async {
    final current = state;
    if (current is! ProductFormReady) return;
    final incoming = event.packaging;
    final previous = current.packagings
        .where((p) => p.id == incoming.id)
        .firstOrNull;
    final storedFlagChanged =
        previous != null &&
        previous.isActive != incoming.isActive &&
        _storedPackagingIds.contains(incoming.id);
    final drafted = storedFlagChanged
        ? incoming.copyWith(isActive: previous.isActive)
        : incoming;

    _update(emit, (r) {
      final packagings = [
        // The default is a radio: picking one here un-picks the others, so
        // the draft never holds two and Guardar never meets INV-01's error
        // for a choice she made correctly.
        for (final packaging in r.packagings)
          if (packaging.id == drafted.id)
            drafted
          else if (drafted.isDefault && packaging.isDefault)
            packaging.copyWith(isDefault: false)
          else
            packaging,
        if (previous == null) drafted,
      ];
      final links = {...r.returnableLinksByPackagingId};
      links[drafted.id] = event.returnableLinks;
      return r.copyWith(
        packagings: packagings,
        returnableLinksByPackagingId: links,
      );
    });
    if (!storedFlagChanged) return;

    final result = await _setPackagingActive(
      SetPackagingActiveParams(
        packagingId: incoming.id,
        isActive: incoming.isActive,
      ),
    );

    // On success, nothing to patch here on purpose (2026-08-16 decision,
    // which corrected an earlier version that duplicated INV-01's promotion
    // rule locally). Whether a sibling was promoted is what the subscribed
    // `watchCatalog` stream reports next, reconciled by `_onCatalogUpdated`.
    if (result case Error(:final error)) {
      // Read again: a catalog emission or a field edit may have landed during
      // the await. A default she gave to a packaging that stayed inactive
      // cannot be saved, so the stored one comes back.
      final latest = state;
      if (latest is! ProductFormReady) return;
      emit(
        latest.copyWith(
          errorMessage: error.message,
          packagings: _reconcileDefault(
            latest.packagings,
            previousDefaultId: _storedDefaultId,
          ),
        ),
      );
    }
  }

  Future<void> _onSubmitted(
    ProductFormSubmitted event,
    Emitter<ProductFormState> emit,
  ) async {
    var current = state;
    if (current is! ProductFormReady || current.isSaving) return;

    // D6.1, decided 2026-12-09: saving a product that is not returnable
    // removes every link other packagings hold to it. If there are any, she
    // sees which ones and confirms before anything is written.
    if (!current.product.isReturnable) {
      emit(current.copyWith(isSaving: true, errorMessage: null));
      final linking = await _repository.findPackagingsLinkingTo(
        current.product.id,
      );

      // A field edit or a catalog update may have landed during the await.
      // Emitting from the snapshot taken before it would overwrite that, and
      // the confirmed save would then write the stale draft (PR #2 review).
      final latest = state;
      if (latest is! ProductFormReady) return;
      current = latest;

      switch (linking) {
        case Error(:final error):
          emit(current.copyWith(isSaving: false, errorMessage: error.message));
          return;
        case Success(:final data) when data.isNotEmpty:
          emit(current.copyWith(isSaving: false, packagingsToUnlink: data));
          return;
        case Success():
        // Nothing links it — save as usual.
      }
    }

    await _save(current, emit);
  }

  Future<void> _onUnlinkConfirmed(
    ProductFormUnlinkConfirmed event,
    Emitter<ProductFormState> emit,
  ) async {
    final current = state;
    if (current is! ProductFormReady || current.packagingsToUnlink == null) {
      return;
    }
    await _save(current.copyWith(packagingsToUnlink: null), emit);
  }

  void _onUnlinkDeclined(
    ProductFormUnlinkDeclined event,
    Emitter<ProductFormState> emit,
  ) => _update(
    emit,
    (r) => r.copyWith(
      packagingsToUnlink: null,
      product: r.product.copyWith(isReturnable: true),
    ),
  );

  Future<void> _save(
    ProductFormReady current,
    Emitter<ProductFormState> emit,
  ) async {
    emit(current.copyWith(isSaving: true, errorMessage: null));

    final result = await _saveProduct(
      SaveProductParams(
        product: current.product,
        isNew: false,
        packagings: current.packagings,
        returnableLinksByPackagingId: current.returnableLinksByPackagingId,
      ),
    );

    switch (result) {
      case Success():
        emit(
          current.copyWith(isSaving: false, saveToken: current.saveToken + 1),
        );
      case Error(:final error):
        emit(current.copyWith(isSaving: false, errorMessage: error.message));
    }
  }

  void _update(
    Emitter<ProductFormState> emit,
    ProductFormReady Function(ProductFormReady) transform,
  ) {
    final current = state;
    if (current is! ProductFormReady) return;
    emit(transform(current).copyWith(errorMessage: null));
  }

  @override
  Future<void> close() async {
    await _catalogSubscription?.cancel();
    await _categoriesSubscription?.cancel();
    return super.close();
  }
}
