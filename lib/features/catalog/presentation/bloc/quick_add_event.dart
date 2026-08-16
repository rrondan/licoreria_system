part of 'quick_add_bloc.dart';

/// What happened on the quick-add form — ADR-0002, rule 4.
@freezed
sealed class QuickAddEvent with _$QuickAddEvent {
  /// The form was opened. [barcode] is pre-filled when arriving from an
  /// unknown scan (BR-93) and `null` from the "Nuevo producto" button.
  /// [chained] selects bulk-load behaviour on a successful save.
  const factory QuickAddEvent.opened({
    required String? barcode,
    required bool chained,
  }) = QuickAddOpened;

  /// The repository emitted the current categories.
  const factory QuickAddEvent.categoriesUpdated(List<Category> categories) =
      QuickAddCategoriesUpdated;

  const factory QuickAddEvent.barcodeChanged(String barcode) =
      QuickAddBarcodeChanged;

  const factory QuickAddEvent.nameChanged(String name) = QuickAddNameChanged;

  const factory QuickAddEvent.categorySelected(String categoryId) =
      QuickAddCategorySelected;

  const factory QuickAddEvent.priceChanged(String priceInput) =
      QuickAddPriceChanged;

  const factory QuickAddEvent.chillableToggled(bool isChillable) =
      QuickAddChillableToggled;

  const factory QuickAddEvent.surchargeChanged(String surchargeInput) =
      QuickAddSurchargeChanged;

  const factory QuickAddEvent.submitted() = QuickAddSubmitted;

  /// Chained mode only: deactivates the product just created.
  const factory QuickAddEvent.undoRequested() = QuickAddUndoRequested;
}
