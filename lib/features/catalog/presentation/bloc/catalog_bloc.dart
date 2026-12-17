import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/category.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product_with_packagings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/stock_exit_type.dart';
import 'package:licoreria_system/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/record_stock_exit_usecase.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/record_stocktake_usecase.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/set_product_active_usecase.dart';

part 'catalog_bloc.freezed.dart';
part 'catalog_event.dart';
part 'catalog_state.dart';

/// The catalog screen's state machine.
///
/// It **reads the repository directly**, and that is the rule rather than a
/// shortcut: ADR-0007 rule 4 and prohibition 8 say a use case has to validate,
/// orchestrate or apply a business rule, and that a body reading
/// `return _repository.x(params.y)` is not one. Listing and filtering do neither.
/// Its commands, deactivating a product, counting its stock and recording a
/// stock exit, go through [SetProductActiveUseCase], [RecordStocktakeUseCase]
/// and [RecordStockExitUseCase], which check the role (BR-113, PR #5 review
/// B1).
///
/// Registered as a **factory** (ADR-0005 rule 3), so reopening the screen never
/// inherits the previous instance's state — the hardest bug to diagnose in a
/// register app.
@injectable
class CatalogBloc extends Bloc<CatalogEvent, CatalogState> {
  CatalogBloc(
    this._repository,
    this._setProductActive,
    this._recordStocktake,
    this._recordStockExit,
  ) : super(const CatalogState.loading()) {
    // Typed handlers — ADR-0002 rule 3. A single `on<CatalogEvent>` with an
    // `event.when(...)` inside is forbidden; two BLoCs in the reference project did
    // that and the two styles coexisted from then on.
    on<CatalogOpened>(_onOpened);
    on<CatalogUpdated>(_onCatalogUpdated);
    on<CatalogCategoriesUpdated>(_onCategoriesUpdated);
    on<CatalogFilterSelected>(_onFilterSelected);
    on<CatalogProductSelected>(_onProductSelected);
    on<CatalogSelectionMoved>(_onSelectionMoved);
    on<CatalogSearchTermEntered>(_onSearchTermEntered);
    on<CatalogBarcodeSubmitted>(_onBarcodeSubmitted);
    on<CatalogSearchCleared>(_onSearchCleared);
    on<CatalogProductCreated>(_onProductCreated);
    on<CatalogProductActiveToggled>(_onProductActiveToggled);
    on<CatalogStocktakeSubmitted>(_onStocktakeSubmitted);
    on<CatalogStockExitSubmitted>(_onStockExitSubmitted);
  }

  final CatalogRepository _repository;
  final SetProductActiveUseCase _setProductActive;
  final RecordStocktakeUseCase _recordStocktake;
  final RecordStockExitUseCase _recordStockExit;

  StreamSubscription<List<ProductWithPackagings>>? _subscription;
  StreamSubscription<List<Category>>? _categoriesSubscription;

  Future<void> _onOpened(
    CatalogOpened event,
    Emitter<CatalogState> emit,
  ) async {
    // No reload event exists anywhere in this BLoC, and that is ADR-0022 working:
    // the repository's stream re-emits on its own when the data changes, so the UI
    // stays consistent without any screen knowing which operations invalidate it.
    await _subscription?.cancel();
    await _categoriesSubscription?.cancel();
    _subscription = _repository.watchCatalog().listen(
      (products) => add(CatalogEvent.catalogUpdated(products)),
    );
    _categoriesSubscription = _repository.watchCategories().listen(
      (categories) => add(CatalogEvent.categoriesUpdated(categories)),
    );
  }

  void _onCatalogUpdated(CatalogUpdated event, Emitter<CatalogState> emit) {
    emit(switch (state) {
      // The first emission, or a fresh one after a failure: the notice the
      // failure carried has been answered by the data arriving.
      CatalogLoading() || CatalogFailure() => CatalogState.ready(
        products: event.products,
        categories: _latestCategories,
        searchTerm: state.currentSearchTerm,
        filter: state.currentFilter,
        selectedProductId: state.currentSelectedProductId,
        isSavingCount: state.isSavingCount,
        countError: state.countError,
      ),
      // A write re-emitted the catalog: the chip and the term stay put, and
      // so does the selected row while it is still in view. A lookup's notice
      // does not — it described the catalog as it was before this emission,
      // as it always has. A count's notice stays while the stock it says is
      // still the stock: the count's own write is one of these emissions.
      final CatalogReady ready => _followingPane(
        _withoutStaleNotice(ready.copyWith(products: event.products)),
      ),
    });
  }

  CatalogReady _withoutStaleNotice(CatalogReady next) {
    final counted = next.countedStock;
    final stillTrue =
        counted != null &&
        next.products.any(
          (entry) =>
              entry.product.id == counted.productId &&
              entry.product.currentStock == counted.units,
        );
    return stillTrue
        ? next
        : next.copyWith(
            notice: null,
            notFoundBarcode: null,
            countedStock: null,
          );
  }

  /// A write can take the selected product out of the view, such as a save in
  /// "Por revisar". With nothing selected yet, the first row stays the default.
  /// A product just created stays selected until the list that holds it arrives.
  CatalogState _followingPane(CatalogReady next) =>
      next.products.any((entry) => entry.product.id == next.selectedProductId)
      ? _pinSelection(next)
      : next;

  void _onCategoriesUpdated(
    CatalogCategoriesUpdated event,
    Emitter<CatalogState> emit,
  ) {
    _latestCategories = event.categories;
    switch (state) {
      // The products have not arrived: nothing to show yet. The list is kept
      // in [_latestCategories] for when they do.
      case CatalogLoading():
        return;
      case final CatalogReady ready:
        emit(ready.copyWith(categories: event.categories));
      case final CatalogFailure failure:
        emit(failure.copyWith(categories: event.categories));
    }
  }

  /// The last category list the stream delivered. The two streams race on
  /// open, and whichever arrives second must not find the other's data gone.
  List<Category> _latestCategories = const [];

  void _onFilterSelected(
    CatalogFilterSelected event,
    Emitter<CatalogState> emit,
  ) => _updateView(emit, filter: event.filter);

  void _onProductSelected(
    CatalogProductSelected event,
    Emitter<CatalogState> emit,
  ) => _updateView(emit, selectedProductId: event.productId);

  void _onSelectionMoved(
    CatalogSelectionMoved event,
    Emitter<CatalogState> emit,
  ) {
    final visible = state.visibleProducts;
    if (visible.isEmpty) return;
    final current = state.selectedEntry;
    final index = current == null ? 0 : visible.indexOf(current);
    final next = (index + event.offset).clamp(0, visible.length - 1);
    _updateView(emit, selectedProductId: visible[next].product.id);
  }

  void _onSearchTermEntered(
    CatalogSearchTermEntered event,
    Emitter<CatalogState> emit,
  ) {
    // In memory, over the catalog already loaded (BR-08). The filtering itself
    // lives on the entity, because what counts as a match is a domain question.
    // A fresh term also drops the previous lookup's notice: it answered a
    // question she is no longer asking.
    emit(
      _pinSelection(switch (state) {
        CatalogLoading() => const CatalogState.loading(),
        final CatalogReady ready => ready.copyWith(
          searchTerm: event.term,
          notice: null,
          notFoundBarcode: null,
        ),
        final CatalogFailure failure => failure.copyWith(
          searchTerm: event.term,
        ),
      }),
    );
  }

  Future<void> _onBarcodeSubmitted(
    CatalogBarcodeSubmitted event,
    Emitter<CatalogState> emit,
  ) async {
    final barcode = event.barcode.trim();
    if (barcode.isEmpty) return;

    final termAtSubmit = state.currentSearchTerm;
    final result = await _repository.findByBarcode(barcode);

    // She typed while the lookup ran: the answer is to a question she is no
    // longer asking, and applying it would clear what she just typed (PR #3
    // review S5). Her term stands; the lookup's outcome is dropped.
    if (state.currentSearchTerm != termAtSubmit) return;

    // Every outcome below clears the name filter and the chip, and it is worth
    // saying why once rather than three times. Enter means "look this code up",
    // not "filter by these digits": leaving the term applied would hide the
    // whole catalog behind a number she never meant as a search, and leaving a
    // chip lit could hide the very product the code found. The field keeps
    // showing what was scanned; the table shows the answer, selected.
    switch (result) {
      case Success(:final data):
        emit(
          CatalogState.ready(
            products: state.allProducts,
            categories: _latestCategories,
            selectedProductId:
                data?.product.id ?? state.currentSelectedProductId,
            notice: data == null
                ? AppStrings.replace(CatalogStrings.barcodeNotFound, {
                    'barcode': barcode,
                  })
                : CatalogStrings.barcodeFound,
            notFoundBarcode: data == null ? barcode : null,
            isSavingCount: state.isSavingCount,
            countError: state.countError,
          ),
        );
      case Error(:final error):
        // The failure state **keeps the products** (ADR-0002 rule 5). A screen that
        // blanks because one lookup failed is worse at a counter than a screen with
        // a warning on it.
        //
        // The UI receives an already-resolved String, never the AppError itself
        // (rule 6).
        emit(
          CatalogState.failure(
            message: error.message,
            products: state.allProducts,
            categories: _latestCategories,
            selectedProductId: state.currentSelectedProductId,
            isSavingCount: state.isSavingCount,
            countError: state.countError,
          ),
        );
    }
  }

  void _onSearchCleared(
    CatalogSearchCleared event,
    Emitter<CatalogState> emit,
  ) {
    emit(
      CatalogState.ready(
        products: state.allProducts,
        categories: _latestCategories,
        filter: state.currentFilter,
        selectedProductId: state.currentSelectedProductId,
        isSavingCount: state.isSavingCount,
        countError: state.countError,
      ),
    );
  }

  void _onProductCreated(
    CatalogProductCreated event,
    Emitter<CatalogState> emit,
  ) {
    emit(
      CatalogState.ready(
        products: state.allProducts,
        categories: _latestCategories,
        selectedProductId: event.productId,
        isSavingCount: state.isSavingCount,
        countError: state.countError,
      ),
    );
  }

  Future<void> _onProductActiveToggled(
    CatalogProductActiveToggled event,
    Emitter<CatalogState> emit,
  ) async {
    final result = await _setProductActive(
      SetProductActiveParams(
        productId: event.productId,
        isActive: event.isActive,
      ),
    );
    // On success, nothing to do here: watchCatalog's own stream re-emits the
    // updated row (ADR-0022) — the same reason this BLoC has no reload event
    // anywhere else. On failure, the notice is shown without losing the list.
    if (result case Error(:final error)) {
      emit(
        CatalogState.failure(
          message: error.message,
          products: state.allProducts,
          categories: _latestCategories,
          searchTerm: state.currentSearchTerm,
          filter: state.currentFilter,
          selectedProductId: state.currentSelectedProductId,
          isSavingCount: state.isSavingCount,
          countError: state.countError,
        ),
      );
    }
  }

  /// BR-65. The dialog that sent it waits for `isSavingCount` to end, so no
  /// other operation may end it or drop `countError` (ADR-0039): a
  /// refusal is its to show, so it stays off the screen behind.
  Future<void> _onStocktakeSubmitted(
    CatalogStocktakeSubmitted event,
    Emitter<CatalogState> emit,
  ) async {
    emit(_counting(isSaving: true));
    final result = await _recordStocktake(
      RecordStocktakeParams(
        productId: event.productId,
        countedUnits: event.countedUnits,
      ),
    );
    switch (result) {
      case Success(:final data):
        emit(
          _saved(
            data == 0
                ? CatalogStrings.stocktakeUnchanged
                : CatalogStrings.stocktakeSaved,
            productId: event.productId,
            productName: event.productName,
            units: event.countedUnits,
          ),
        );
      case Error(:final error):
        emit(_counting(isSaving: false, error: error.message));
    }
  }

  /// BR-62, BR-63. Its dialog waits as the count's does. The stock it says is
  /// the one the transaction left, not the one on screen less what went out.
  Future<void> _onStockExitSubmitted(
    CatalogStockExitSubmitted event,
    Emitter<CatalogState> emit,
  ) async {
    emit(_counting(isSaving: true));
    // Only an external withdrawal is paid for (BR-63).
    final paid = event.type == StockExitType.externalWithdrawal
        ? event.amount
        : null;
    final result = await _recordStockExit(
      RecordStockExitParams(
        productId: event.productId,
        type: event.type,
        units: event.units,
        reason: event.reason,
        amount: paid,
      ),
    );
    switch (result) {
      case Success(data: final stock):
        emit(
          _saved(
            [
              CatalogStrings.stockExitSaved,
              if (paid != null)
                AppStrings.replace(CatalogStrings.stockExitCashIn, {
                  'amount': Money.format(paid),
                }),
            ].join(' '),
            productId: event.productId,
            productName: event.productName,
            units: stock,
          ),
        );
      case Error(:final error):
        emit(_counting(isSaving: false, error: error.message));
    }
  }

  /// A count or an exit was recorded: [notice] says that the product has
  /// [units] now, until that stops being true.
  CatalogState _saved(
    String notice, {
    required String productId,
    required String productName,
    required int units,
  }) => CatalogState.ready(
    products: state.allProducts,
    categories: _latestCategories,
    searchTerm: state.currentSearchTerm,
    filter: state.currentFilter,
    selectedProductId: state.currentSelectedProductId,
    notice: AppStrings.replace(notice, {
      'name': productName,
      'count': Money.formatQuantity(units),
    }),
    countedStock: (productId: productId, units: units),
  );

  CatalogState _counting({required bool isSaving, String? error}) =>
      switch (state) {
        CatalogLoading() => const CatalogState.loading(),
        final CatalogReady ready => ready.copyWith(
          isSavingCount: isSaving,
          countError: error,
        ),
        final CatalogFailure failure => failure.copyWith(
          isSavingCount: isSaving,
          countError: error,
        ),
      };

  /// Changes what she is looking at — the chip or the selected row — without
  /// touching the data, in whichever variant the screen is in.
  void _updateView(
    Emitter<CatalogState> emit, {
    CatalogFilter? filter,
    String? selectedProductId,
  }) {
    emit(
      _pinSelection(switch (state) {
        CatalogLoading() => const CatalogState.loading(),
        final CatalogReady ready => ready.copyWith(
          filter: filter ?? ready.filter,
          selectedProductId: selectedProductId ?? ready.selectedProductId,
        ),
        final CatalogFailure failure => failure.copyWith(
          filter: filter ?? failure.filter,
          selectedProductId: selectedProductId ?? failure.selectedProductId,
        ),
      }),
    );
  }

  /// Makes the selection what the pane shows. When a chip, a term or a write
  /// hides the selected product, the pane falls back to the first visible row; the
  /// selection now follows it, so going back to "Todas" stays on the product
  /// she was looking at instead of jumping to one she no longer sees (PR #3
  /// review S4). With nothing visible, the old selection is kept: an empty
  /// table shows no product to follow.
  CatalogState _pinSelection(CatalogState next) {
    final shown = next.selectedEntry?.product.id;
    if (shown == null) return next;
    return switch (next) {
      CatalogLoading() => next,
      final CatalogReady ready => ready.copyWith(selectedProductId: shown),
      final CatalogFailure failure => failure.copyWith(
        selectedProductId: shown,
      ),
    };
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    await _categoriesSubscription?.cancel();
    return super.close();
  }
}
