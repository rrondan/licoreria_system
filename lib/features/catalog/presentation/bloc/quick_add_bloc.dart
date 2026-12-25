import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/domain/entities/category.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product_with_packagings.dart';
import 'package:licoreria_system/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/quick_add_product_usecase.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/set_product_active_usecase.dart';
import 'package:licoreria_system/features/catalog/presentation/forms/catalog_field_validators.dart';

part 'quick_add_bloc.freezed.dart';
part 'quick_add_event.dart';
part 'quick_add_state.dart';

/// Quick add — BR-93. One BLoC, two screens.
///
/// **Creation in this system happens exactly one way**: this form, whether it
/// is opened by an unknown scanned barcode, by the "Nuevo producto" button on
/// the catalog listing, or chained from bulk load mode (2026-08-16 decision).
/// The full product form (`ProductFormBloc`) never creates — it only edits
/// what already exists, which is where the fields quick add defaults
/// (`reorderLevel`, `isReturnable`) get filled in for real.
///
/// [QuickAddReady.chained] is the only thing that changes between the two
/// screens: not chained, a successful save leaves the form ready to navigate
/// away; chained, it resets to a blank entry — keeping the category and the
/// chilled toggle, which is what "walking the shop by shelf" means — adds it
/// to [QuickAddReady.sessionAdded], and remembers what it just created so
/// [QuickAddUndoRequested] has something to act on.
///
/// **Undo deactivates, it does not delete.** A hard delete would need its own
/// repository method and cuts against the Phase 1 rule that nothing is
/// destroyed from the UI; a misread scan corrected within the same session is
/// invisible again the instant it is deactivated, which is what undo needs to
/// accomplish. Flagged for review in the session report.
@injectable
class QuickAddBloc extends Bloc<QuickAddEvent, QuickAddState> {
  QuickAddBloc(this._repository, this._quickAddProduct, this._setProductActive)
    : super(const QuickAddState.loading()) {
    on<QuickAddOpened>(_onOpened);
    on<QuickAddCategoriesUpdated>(_onCategoriesUpdated);
    on<QuickAddBarcodeChanged>(_onBarcodeChanged);
    on<QuickAddNameChanged>(_onNameChanged);
    on<QuickAddCategorySelected>(_onCategorySelected);
    on<QuickAddPriceChanged>(_onPriceChanged);
    on<QuickAddChillableToggled>(_onChillableToggled);
    on<QuickAddSurchargeChanged>(_onSurchargeChanged);
    on<QuickAddSubmitted>(_onSubmitted);
    on<QuickAddUndoRequested>(_onUndoRequested);
  }

  final CatalogRepository _repository;
  final QuickAddProductUseCase _quickAddProduct;
  final SetProductActiveUseCase _setProductActive;

  StreamSubscription<List<Category>>? _categoriesSubscription;

  /// The code the form opened with: a scan that sent her here, not something
  /// she wrote.
  String? _openedBarcode;

  /// Whether the form holds something she typed or scanned and has not saved
  /// (D50). The code it opened with does not count, nor the category and the
  /// chilled switch a bulk-load session carries over. Not chained, a save keeps
  /// the fields as they were, but the product is stored (issue #74).
  bool get hasWrittenInput => switch (state) {
    QuickAddLoading() => false,
    QuickAddReady(chained: false, :final saveToken) when saveToken > 0 => false,
    QuickAddReady(
      :final name,
      :final priceInput,
      :final surchargeInput,
      :final barcode,
    ) =>
      name.trim().isNotEmpty ||
          priceInput.trim().isNotEmpty ||
          surchargeInput.trim().isNotEmpty ||
          (barcode ?? '').trim().isNotEmpty &&
              (barcode ?? '').trim() != (_openedBarcode ?? '').trim(),
  };

  Future<void> _onOpened(
    QuickAddOpened event,
    Emitter<QuickAddState> emit,
  ) async {
    _openedBarcode = event.barcode;
    await _categoriesSubscription?.cancel();
    _categoriesSubscription = _repository.watchCategories().listen(
      (categories) => add(QuickAddEvent.categoriesUpdated(categories)),
    );

    emit(
      QuickAddState.ready(
        chained: event.chained,
        categories: const [],
        barcode: event.barcode,
        name: '',
        categoryId: null,
        priceInput: '',
        isChillable: false,
        surchargeInput: '',
      ),
    );
  }

  void _onCategoriesUpdated(
    QuickAddCategoriesUpdated event,
    Emitter<QuickAddState> emit,
  ) {
    final current = state;
    if (current is! QuickAddReady) return;
    // None is chosen for her: a product left in the first category says nothing
    // about being in the wrong one (issue #72).
    emit(current.copyWith(categories: event.categories));
  }

  void _onBarcodeChanged(
    QuickAddBarcodeChanged event,
    Emitter<QuickAddState> emit,
  ) => _update(emit, (ready) => ready.copyWith(barcode: event.barcode));

  void _onNameChanged(QuickAddNameChanged event, Emitter<QuickAddState> emit) =>
      _update(emit, (ready) => ready.copyWith(name: event.name));

  void _onCategorySelected(
    QuickAddCategorySelected event,
    Emitter<QuickAddState> emit,
  ) => _update(
    emit,
    // She picked this one herself: it is no longer the inherited default.
    (ready) => ready.copyWith(
      categoryId: event.categoryId,
      categoryIsInherited: false,
    ),
  );

  void _onPriceChanged(
    QuickAddPriceChanged event,
    Emitter<QuickAddState> emit,
  ) => _update(emit, (ready) => ready.copyWith(priceInput: event.priceInput));

  void _onChillableToggled(
    QuickAddChillableToggled event,
    Emitter<QuickAddState> emit,
  ) => _update(
    emit,
    (ready) => ready.copyWith(
      isChillable: event.isChillable,
      // She touched the toggle herself: it is no longer the inherited value.
      chillableIsInherited: false,
      // Hiding the field when it no longer applies (2026-08-16 decision: never
      // show a disabled or zeroed field, each visible field is a tab stop) also
      // means clearing what it held, so re-enabling starts blank rather than
      // resurrecting a stale value.
      surchargeInput: event.isChillable ? ready.surchargeInput : '',
    ),
  );

  void _onSurchargeChanged(
    QuickAddSurchargeChanged event,
    Emitter<QuickAddState> emit,
  ) => _update(
    emit,
    (ready) => ready.copyWith(surchargeInput: event.surchargeInput),
  );

  Future<void> _onSubmitted(
    QuickAddSubmitted event,
    Emitter<QuickAddState> emit,
  ) async {
    final current = state;
    if (current is! QuickAddReady || current.isSaving) return;

    final validationError = _validate(current);
    if (validationError != null) {
      emit(current.copyWith(errorMessage: validationError));
      return;
    }

    emit(current.copyWith(isSaving: true, errorMessage: null));

    final result = await _quickAddProduct(
      QuickAddProductParams(
        barcode: (current.barcode ?? '').trim(),
        name: current.name.trim(),
        categoryId: current.categoryId!,
        price: Money.parse(current.priceInput)!,
        isChillable: current.isChillable,
        chilledSurcharge: current.isChillable
            ? Money.parse(current.surchargeInput)
            : null,
      ),
    );

    // Read again: an undo may have finished during the await, and emitting
    // from the snapshot taken before it would bring its product back into the
    // session list (PR #3 review S3).
    final latest = state;
    if (latest is! QuickAddReady) return;

    switch (result) {
      case Success(:final data):
        final base = latest.copyWith(
          isSaving: false,
          saveToken: latest.saveToken + 1,
          lastAddedProductId: data.product.id,
          lastAddedName: data.product.name,
          sessionAdded: [data, ...latest.sessionAdded],
        );
        emit(
          latest.chained
              ? base.copyWith(
                  // Chained: reset to a blank entry, keeping category and
                  // chilled toggle — walking the shop by shelf means the next
                  // scan is usually the same category (2026-08-16 decision).
                  // Both are marked inherited so the form shows they were
                  // carried over, not chosen for this product — an invisible
                  // default is a default nobody reviews.
                  barcode: null,
                  name: '',
                  priceInput: '',
                  surchargeInput: '',
                  categoryIsInherited: true,
                  chillableIsInherited: true,
                )
              : base,
        );
      case Error(:final error):
        emit(latest.copyWith(isSaving: false, errorMessage: error.message));
    }
  }

  /// Undoes the last product, and only that one. Refused while a save is in
  /// flight ([QuickAddState.canUndo]): which product is "last" is exactly what
  /// that save is about to change.
  Future<void> _onUndoRequested(
    QuickAddUndoRequested event,
    Emitter<QuickAddState> emit,
  ) async {
    final current = state;
    if (current is! QuickAddReady || !current.canUndo) return;
    final undoId = current.lastAddedProductId!;

    final result = await _setProductActive(
      SetProductActiveParams(productId: undoId, isActive: false),
    );

    // Read again, for the same reason as in `_onSubmitted`: a save that
    // finished during the await must not be overwritten. Only the undone
    // product leaves; a newer "last added" stays undoable (PR #3 review S3).
    final latest = state;
    if (latest is! QuickAddReady) return;
    final stillLast = latest.lastAddedProductId == undoId;

    switch (result) {
      case Success():
        emit(
          latest.copyWith(
            lastAddedProductId: stillLast ? null : latest.lastAddedProductId,
            lastAddedName: stillLast ? null : latest.lastAddedName,
            sessionAdded: [
              for (final entry in latest.sessionAdded)
                if (entry.product.id != undoId) entry,
            ],
            undoToken: latest.undoToken + 1,
          ),
        );
      case Error(:final error):
        emit(latest.copyWith(errorMessage: error.message));
    }
  }

  void _update(
    Emitter<QuickAddState> emit,
    QuickAddReady Function(QuickAddReady) transform,
  ) {
    final current = state;
    if (current is! QuickAddReady) return;
    emit(transform(current).copyWith(errorMessage: null));
  }

  /// The same validators the form runs (ADR-0039, decision 8; PR #8 review,
  /// S10): the form has already shown these under their fields, so this only
  /// guards an event that did not come from it.
  String? _validate(QuickAddReady ready) =>
      CatalogFieldValidators.name(ready.name) ??
      CatalogFieldValidators.category(ready.categoryId) ??
      CatalogFieldValidators.price(ready.priceInput) ??
      (ready.isChillable
          ? CatalogFieldValidators.surcharge(ready.surchargeInput)
          : null);

  @override
  Future<void> close() async {
    await _categoriesSubscription?.cancel();
    return super.close();
  }
}
