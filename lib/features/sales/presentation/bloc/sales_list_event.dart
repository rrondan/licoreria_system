part of 'sales_list_bloc.dart';

@freezed
sealed class SalesListEvent with _$SalesListEvent {
  /// The tab opened: start reading the session's sales and its status.
  const factory SalesListEvent.started() = SalesListStarted;

  const factory SalesListEvent.salesUpdated(SessionSales? sales) =
      SalesListSalesUpdated;

  const factory SalesListEvent.sellingStatusUpdated(SellingStatus status) =
      SalesListSellingStatusUpdated;

  const factory SalesListEvent.boletaBookUpdated(BoletaBook book) =
      SalesListBoletaBookUpdated;

  const factory SalesListEvent.loadFailed() = SalesListLoadFailed;

  /// The receipt number typed in the search field (F7 step 1).
  const factory SalesListEvent.queryChanged(String query) =
      SalesListQueryChanged;

  /// A sale picked with the mouse.
  const factory SalesListEvent.saleSelected(String saleId) =
      SalesListSaleSelected;

  /// Up or down in the list.
  const factory SalesListEvent.selectionMoved(int delta) =
      SalesListSelectionMoved;

  /// She confirmed the void dialog.
  const factory SalesListEvent.voidSubmitted({
    required Sale sale,
    required String reason,
    required bool allowOverdraw,
  }) = SalesListVoidSubmitted;

  /// She recorded, corrected or took off (`null`) a sale's Boleta (BR-41).
  const factory SalesListEvent.boletaSubmitted({
    required Sale sale,
    required Boleta? boleta,
  }) = SalesListBoletaSubmitted;

  /// "Reimprimir ticket" on a completed sale (ADR-0027).
  const factory SalesListEvent.reprintRequested(Sale sale) =
      SalesListReprintRequested;

  /// The page reopened the void dialog for a refusal she may confirm
  /// (BR-77): the request is taken, so it opens once.
  const factory SalesListEvent.overdrawRetryShown() =
      SalesListOverdrawRetryShown;

  const factory SalesListEvent.messageDismissed() = SalesListMessageDismissed;
}
