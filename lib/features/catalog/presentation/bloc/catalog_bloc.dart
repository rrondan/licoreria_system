import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product_with_packagings.dart';
import 'package:licoreria_system/features/catalog/domain/repositories/catalog_repository.dart';

part 'catalog_bloc.freezed.dart';
part 'catalog_event.dart';
part 'catalog_state.dart';

/// The catalog screen's state machine.
///
/// It talks to the **repository directly and has no use cases**, and that is the
/// rule rather than a shortcut: ADR-0007 rule 4 and prohibition 8 say a use case has
/// to validate, orchestrate or apply a business rule, and that a body reading
/// `return _repository.x(params.y)` is not one. Listing and filtering do neither.
/// The first real use cases arrive with Phase 1's write path.
///
/// Registered as a **factory** (ADR-0005 rule 3), so reopening the screen never
/// inherits the previous instance's state — the hardest bug to diagnose in a
/// register app.
@injectable
class CatalogBloc extends Bloc<CatalogEvent, CatalogState> {
  CatalogBloc(this._repository) : super(const CatalogState.loading()) {
    // Typed handlers — ADR-0002 rule 3. A single `on<CatalogEvent>` with an
    // `event.when(...)` inside is forbidden; two BLoCs in the reference project did
    // that and the two styles coexisted from then on.
    on<CatalogOpened>(_onOpened);
    on<CatalogUpdated>(_onCatalogUpdated);
    on<CatalogSearchTermEntered>(_onSearchTermEntered);
    on<CatalogBarcodeSubmitted>(_onBarcodeSubmitted);
    on<CatalogSearchCleared>(_onSearchCleared);
    on<CatalogProductActiveToggled>(_onProductActiveToggled);
  }

  final CatalogRepository _repository;

  StreamSubscription<List<ProductWithPackagings>>? _subscription;

  Future<void> _onOpened(CatalogOpened event, Emitter<CatalogState> emit) async {
    // No reload event exists anywhere in this BLoC, and that is ADR-0022 working:
    // the repository's stream re-emits on its own when the data changes, so the UI
    // stays consistent without any screen knowing which operations invalidate it.
    await _subscription?.cancel();
    _subscription = _repository.watchCatalog().listen(
      (products) => add(CatalogEvent.catalogUpdated(products)),
    );
  }

  void _onCatalogUpdated(CatalogUpdated event, Emitter<CatalogState> emit) {
    emit(
      CatalogState.ready(
        products: event.products,
        searchTerm: state.currentSearchTerm,
      ),
    );
  }

  void _onSearchTermEntered(
    CatalogSearchTermEntered event,
    Emitter<CatalogState> emit,
  ) {
    // In memory, over the catalog already loaded (BR-08). The filtering itself
    // lives on the entity, because what counts as a match is a domain question.
    emit(
      switch (state) {
        CatalogLoading() => const CatalogState.loading(),
        CatalogReady(:final products) => CatalogState.ready(
          products: products,
          searchTerm: event.term,
        ),
        CatalogFailure(:final message, :final products) => CatalogState.failure(
          message: message,
          products: products,
          searchTerm: event.term,
        ),
      },
    );
  }

  Future<void> _onBarcodeSubmitted(
    CatalogBarcodeSubmitted event,
    Emitter<CatalogState> emit,
  ) async {
    final barcode = event.barcode.trim();
    if (barcode.isEmpty) return;

    final result = await _repository.findByBarcode(barcode);
    final products = _allProducts;

    // Every outcome below clears the name filter, and it is worth saying why once
    // rather than three times. Enter means "look this code up", not "filter by
    // these digits": leaving the term applied would hide the whole catalog behind
    // a number she never meant as a search. The field keeps showing what was
    // scanned; the list shows the answer.
    switch (result) {
      case Success(:final data):
        emit(
          CatalogState.ready(
            products: products,
            highlightedProductId: data?.product.id,
            notice: data == null
                ? AppStrings.replace(CatalogStrings.barcodeNotFound, {
                    'barcode': barcode,
                  })
                : CatalogStrings.barcodeFound,
            notFoundBarcode: data == null ? barcode : null,
          ),
        );
      case Error(:final error):
        // The failure state **keeps the products** (ADR-0002 rule 5). A screen that
        // blanks because one lookup failed is worse at a counter than a screen with
        // a warning on it.
        //
        // The UI receives an already-resolved String, never the AppError itself
        // (rule 6).
        emit(CatalogState.failure(message: error.message, products: products));
    }
  }

  void _onSearchCleared(
    CatalogSearchCleared event,
    Emitter<CatalogState> emit,
  ) {
    emit(CatalogState.ready(products: _allProducts));
  }

  Future<void> _onProductActiveToggled(
    CatalogProductActiveToggled event,
    Emitter<CatalogState> emit,
  ) async {
    final result = await _repository.setProductActive(
      event.productId,
      isActive: event.isActive,
    );
    // On success, nothing to do here: watchCatalog's own stream re-emits the
    // updated row (ADR-0022) — the same reason this BLoC has no reload event
    // anywhere else. On failure, the notice is shown without losing the list.
    if (result case Error(:final error)) {
      emit(CatalogState.failure(message: error.message, products: _allProducts));
    }
  }

  List<ProductWithPackagings> get _allProducts => switch (state) {
    CatalogLoading() => const [],
    CatalogReady(:final products) => products,
    CatalogFailure(:final products) => products,
  };

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
