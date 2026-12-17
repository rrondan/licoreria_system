part of 'catalog_bloc.dart';

/// What happened — ADR-0002, rule 4.
///
/// **Events are named in the past tense**, because an event is a fact that has
/// already occurred, not an instruction. `searchTermEntered`, never `search`. The
/// reference project named 19 of its 32 events imperatively (`loadX`, `refresh`),
/// which turns the BLoC into a remote control and makes it impossible to tell a user
/// action from a request the code made of itself.
@freezed
sealed class CatalogEvent with _$CatalogEvent {
  /// The screen was opened. Subscribes to the catalog stream.
  const factory CatalogEvent.opened() = CatalogOpened;

  /// The repository emitted a new catalog.
  ///
  /// Internal: the BLoC raises it on itself when the stream fires. It exists as an
  /// event rather than as a direct `emit` so that every state transition goes
  /// through one place and `bloc_test` can assert the sequence.
  ///
  /// The stream is **already deduplicated** at the repository boundary (ADR-0033),
  /// so this does not fire on a write that changed nothing, and the BLoC does not
  /// defend itself against repeats.
  const factory CatalogEvent.catalogUpdated(
    List<ProductWithPackagings> products,
  ) = CatalogUpdated;

  /// The repository emitted the category list — for the table's column and
  /// the filter chips. Internal, like [CatalogEvent.catalogUpdated].
  const factory CatalogEvent.categoriesUpdated(List<Category> categories) =
      CatalogCategoriesUpdated;

  /// She picked a chip above the table.
  const factory CatalogEvent.filterSelected(CatalogFilter filter) =
      CatalogFilterSelected;

  /// She clicked a row: its detail goes to the side pane.
  const factory CatalogEvent.productSelected(String productId) =
      CatalogProductSelected;

  /// ↑ or ↓ from the search field: the selection moves [offset] rows within
  /// what the table shows, and stops at either end rather than wrapping — a
  /// wrap at a counter reads as the list having jumped.
  const factory CatalogEvent.selectionMoved(int offset) = CatalogSelectionMoved;

  /// She typed in the search field.
  ///
  /// Filtering happens in memory over the already-loaded catalog (BR-08), so this
  /// does not touch the database. With 50 to 70 products a query per keystroke
  /// would be slower and no more correct.
  const factory CatalogEvent.searchTermEntered(String term) =
      CatalogSearchTermEntered;

  /// Enter was pressed, or the scanner finished a scan — which is the same thing:
  /// the scanner types the code and presses Enter (BR-92).
  ///
  /// Unlike the name filter, this is an exact lookup against the database, because
  /// BR-04 makes a duplicate barcode an error worth reporting rather than a match
  /// worth guessing at.
  const factory CatalogEvent.barcodeSubmitted(String barcode) =
      CatalogBarcodeSubmitted;

  /// The search was cleared, by the button or by emptying the field.
  const factory CatalogEvent.searchCleared() = CatalogSearchCleared;

  /// She is back from creating [productId]: it is the one selected, with the
  /// search and the chip cleared, since either could hide it.
  const factory CatalogEvent.productCreated(String productId) =
      CatalogProductCreated;

  /// The deactivate/reactivate action on a product row — immediate and
  /// reversible from this same screen (2026-08-16 decision). Not a use case:
  /// it is exactly the one-line forward prohibition 8 forbids one from being.
  const factory CatalogEvent.productActiveToggled(
    String productId,
    bool isActive,
  ) = CatalogProductActiveToggled;

  /// She counted a product and saved: its stock is to become [countedUnits]
  /// (BR-65). [productName] is the one the dialog showed, for the notice: the
  /// product may have left the list by the time the count is saved.
  const factory CatalogEvent.stocktakeSubmitted(
    String productId,
    String productName,
    int countedUnits,
  ) = CatalogStocktakeSubmitted;

  /// She recorded that [units] of a product left without a sale (BR-62).
  /// [productName] is the one the dialog showed, as in
  /// [CatalogEvent.stocktakeSubmitted]. [amount] is what was paid for an
  /// external withdrawal, in céntimos, or `null` (BR-63).
  const factory CatalogEvent.stockExitSubmitted({
    required String productId,
    required String productName,
    required StockExitType type,
    required int units,
    required String reason,
    required int? amount,
  }) = CatalogStockExitSubmitted;
}
