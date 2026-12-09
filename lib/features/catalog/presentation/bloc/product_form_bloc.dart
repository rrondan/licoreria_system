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
/// The two exceptions, and why they are exceptions: [ProductFormPackagingActiveToggled]
/// calls the repository **immediately**, the same as deactivating the product
/// itself from the catalog listing — reversible, single-field, and it needs
/// INV-01's live promotion query, which only the repository can run against
/// what is actually in the database right now. A packaging still being
/// drafted (never saved) has no server row to toggle, so the UI never offers
/// the action on one. **The BLoC does not predict the promotion locally** —
/// an earlier version did, duplicating the rule, corrected 2026-08-16. The
/// draft picks up the new `isDefault` the same way it picks up everything
/// else the datasource decided: from the next `watchCatalog` emission,
/// reconciled in `_onCatalogUpdated`.
@injectable
class ProductFormBloc extends Bloc<ProductFormEvent, ProductFormState> {
  ProductFormBloc(this._repository, this._saveProduct)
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
    on<ProductFormPackagingActiveToggled>(_onPackagingActiveToggled);
    on<ProductFormSubmitted>(_onSubmitted);
    on<ProductFormUnlinkConfirmed>(_onUnlinkConfirmed);
    on<ProductFormUnlinkDeclined>(_onUnlinkDeclined);
    on<ProductFormRetryRequested>(_onRetryRequested);
  }

  final CatalogRepository _repository;
  final SaveProductUseCase _saveProduct;

  StreamSubscription<List<ProductWithPackagings>>? _catalogSubscription;
  StreamSubscription<List<Category>>? _categoriesSubscription;
  String? _productId;
  bool _seeded = false;
  List<Category> _latestCategories = const [];
  Map<String, List<PackagingReturnable>> _storedLinks = const {};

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
    // Only the parts an immediate, independent action can change (INV-01
    // promotion) are reconciled from the stream; everything else stays what
    // the draft has, so an unsaved edit is never clobbered by an unrelated
    // write elsewhere.
    final fresh = event.products
        .where((entry) => entry.product.id == current.product.id)
        .toList();
    if (fresh.isEmpty) return;
    final freshById = {for (final p in fresh.single.packagings) p.id: p};

    emit(
      current.copyWith(
        returnableProducts: returnableProducts,
        packagings: [
          for (final packaging in current.packagings)
            if (freshById[packaging.id] case final serverPackaging?)
              packaging.copyWith(
                isActive: serverPackaging.isActive,
                isDefault: serverPackaging.isDefault,
              )
            else
              packaging,
        ],
      ),
    );
  }

  void _onNameChanged(ProductFormNameChanged event, Emitter<ProductFormState> emit) =>
      _update(emit, (r) => r.copyWith(product: r.product.copyWith(name: event.name)));

  void _onCategorySelected(
    ProductFormCategorySelected event,
    Emitter<ProductFormState> emit,
  ) => _update(
    emit,
    (r) => r.copyWith(product: r.product.copyWith(categoryId: event.categoryId)),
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
    (r) => r.copyWith(
      product: r.product.copyWith(isChillable: event.isChillable),
    ),
  );

  /// Adds a new draft packaging or replaces an existing one by `id` — the
  /// packaging dialog's result, whichever it was. Never touches the server:
  /// see the class doc for why this waits for [ProductFormSubmitted].
  void _onPackagingSaved(
    ProductFormPackagingSaved event,
    Emitter<ProductFormState> emit,
  ) => _update(emit, (r) {
    final index = r.packagings.indexWhere((p) => p.id == event.packaging.id);
    final packagings = [...r.packagings];
    if (index == -1) {
      packagings.add(event.packaging);
    } else {
      packagings[index] = event.packaging;
    }
    final links = {...r.returnableLinksByPackagingId};
    links[event.packaging.id] = event.returnableLinks;
    return r.copyWith(
      packagings: packagings,
      returnableLinksByPackagingId: links,
    );
  });

  Future<void> _onPackagingActiveToggled(
    ProductFormPackagingActiveToggled event,
    Emitter<ProductFormState> emit,
  ) async {
    final current = state;
    if (current is! ProductFormReady) return;

    final result = await _repository.setPackagingActive(
      event.packagingId,
      isActive: event.isActive,
    );

    switch (result) {
      case Success():
        // Nothing to patch here on purpose (2026-08-16 decision, corrects an
        // earlier version of this method that duplicated INV-01's promotion
        // rule locally). The datasource is the only place that rule lives:
        // whether a sibling gets promoted to default is exactly what the
        // already-subscribed `watchCatalog` stream reports next, reconciled
        // by `_onCatalogUpdated` the same way every other write to this
        // table is. Deriving the draft from that state, rather than
        // re-deriving the rule itself, is what keeps there being exactly one
        // place INV-01 is coded.
        break;
      case Error(:final error):
        emit(current.copyWith(errorMessage: error.message));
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
