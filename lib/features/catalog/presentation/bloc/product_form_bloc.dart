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
import 'package:licoreria_system/features/catalog/domain/usecases/packaging_default_rule.dart';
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
/// **A stored packaging's active flag is drafted too**, since 2026-12-18
/// (D45.3, decided by the owner on the audit of #45). Until then it went to
/// the repository as soon as the packaging dialog closed, because INV-01's
/// promotion of another default was a query only the repository ran, and
/// leaving the form without "Guardar" kept that one change. The promotion is
/// now [PackagingDefaultRule], read here against the draft and by the
/// repository against the rows, so the table shows the new default before she
/// saves (D46.2) and nothing at all is written until she does.
///
/// The state keeps what the form loaded, so the page can ask before leaving
/// drops the draft ([ProductFormReady.hasUnsavedChanges]). Once seeded, the
/// catalog stream refreshes the returnable products the dialog offers and the
/// packagings she has not touched: the form stays open in its tab while a
/// sale is made, and quick add can reactivate one of them there. What she
/// changed is hers until she saves.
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

    final match = event.products
        .where((entry) => entry.product.id == _productId)
        .firstOrNull;
    final current = state;

    if (!_seeded) {
      if (match == null) return;
      _seeded = true;
      emit(
        ProductFormState.ready(
          product: match.product,
          packagings: match.packagings,
          returnableLinksByPackagingId: _storedLinks,
          returnableProducts: returnableProducts,
          categories: _latestCategories,
          stored: match,
          storedLinks: _storedLinks,
        ),
      );
      return;
    }

    if (current is! ProductFormReady) return;
    final stored = current.stored;
    if (match == null || stored == null) {
      emit(current.copyWith(returnableProducts: returnableProducts));
      return;
    }

    // `saveProduct` writes every packaging of the draft back whole, so one
    // left as the form opened would undo what quick add stored since. Only
    // [stored]'s packagings move: its product does not, because a sale changes
    // the stock and leaving would then ask about a change she did not make.
    final before = {for (final p in stored.packagings) p.id: p};
    final now = {for (final p in match.packagings) p.id: p};
    emit(
      current.copyWith(
        returnableProducts: returnableProducts,
        packagings: [
          for (final draft in current.packagings)
            _refreshed(draft, before: before[draft.id], now: now[draft.id]),
        ],
        stored: stored.copyWith(packagings: match.packagings),
      ),
    );
  }

  /// [draft] after the stream reports its row as [now], when it was [before].
  ///
  /// Untouched, it is the row. Changed, it stays hers, but for an active flag
  /// she did not switch: that is the one field written outside this form, and
  /// her new price must not set aside again what quick add brought back.
  static Packaging _refreshed(
    Packaging draft, {
    required Packaging? before,
    required Packaging? now,
  }) {
    if (before == null || now == null) return draft;
    if (draft.copyWith(updatedAt: 0) == before.copyWith(updatedAt: 0)) {
      return now;
    }
    return draft.isActive == before.isActive
        ? draft.copyWith(isActive: now.isActive)
        : draft;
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
  /// packaging dialog's result, whichever it was. Drafted whole, the active
  /// flag too (D45.3).
  ///
  /// Setting the default aside, which the dialog does by switching it off,
  /// hands the default to [PackagingDefaultRule.successor] in the draft, the
  /// same as the repository does to the rows (D46.2).
  void _onPackagingSaved(
    ProductFormPackagingSaved event,
    Emitter<ProductFormState> emit,
  ) {
    final incoming = event.packaging;
    _update(emit, (r) {
      final previous = r.packagings
          .where((p) => p.id == incoming.id)
          .firstOrNull;
      var packagings = [
        // The default is a radio: picking one here un-picks the others, so
        // the draft never holds two and Guardar never meets INV-01's error
        // for a choice she made correctly.
        for (final packaging in r.packagings)
          if (packaging.id == incoming.id)
            incoming
          else if (incoming.isDefault && packaging.isDefault)
            packaging.copyWith(isDefault: false)
          else
            packaging,
        if (previous == null) incoming,
      ];
      final setAside =
          previous != null &&
          previous.isDefault &&
          previous.isActive &&
          !incoming.isActive;
      if (setAside) {
        final successor = PackagingDefaultRule.successor(packagings);
        if (successor != null) {
          packagings = [
            for (final packaging in packagings)
              packaging.id == successor.id
                  ? packaging.copyWith(isDefault: true)
                  : packaging,
          ];
        }
      }
      final links = {...r.returnableLinksByPackagingId};
      links[incoming.id] = event.returnableLinks;
      return r.copyWith(
        packagings: packagings,
        returnableLinksByPackagingId: links,
      );
    });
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
        // The draft is what is stored now, so leaving asks nothing.
        emit(
          current.copyWith(
            isSaving: false,
            saveToken: current.saveToken + 1,
            stored: ProductWithPackagings(
              product: current.product,
              packagings: current.packagings,
            ),
            storedLinks: current.returnableLinksByPackagingId,
          ),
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
