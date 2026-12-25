part of 'sale_bloc.dart';

@freezed
sealed class SaleEvent with _$SaleEvent {
  /// The screen opened: start reading the catalog and the session.
  const factory SaleEvent.started() = SaleStarted;

  const factory SaleEvent.catalogUpdated(List<SellablePackaging> catalog) =
      SaleCatalogUpdated;

  const factory SaleEvent.sellingStatusUpdated(SellingStatus status) =
      SaleSellingStatusUpdated;

  /// What the license allows now (BR-128).
  const factory SaleEvent.licenseUpdated(LicenseStatus license) =
      SaleLicenseUpdated;

  const factory SaleEvent.boletaBookUpdated(BoletaBook book) =
      SaleBoletaBookUpdated;

  const factory SaleEvent.tabCustomersUpdated(List<TabCustomer> customers) =
      SaleTabCustomersUpdated;

  const factory SaleEvent.loadFailed() = SaleLoadFailed;

  /// The text in the search field changed (BR-08).
  const factory SaleEvent.queryChanged(String query) = SaleQueryChanged;

  /// Up or down in the name results.
  const factory SaleEvent.resultHighlightMoved(int delta) =
      SaleResultHighlightMoved;

  /// A code was scanned or typed, with the quantity typed before it.
  const factory SaleEvent.barcodeEntered({
    required String barcode,
    required int quantity,
  }) = SaleBarcodeEntered;

  /// A packaging was chosen from the name results.
  const factory SaleEvent.packagingPicked({
    required String packagingId,
    required int quantity,
  }) = SalePackagingPicked;

  const factory SaleEvent.lineSelected(int? index) = SaleLineSelected;

  /// Up or down in the cart.
  const factory SaleEvent.lineSelectionMoved(int delta) =
      SaleLineSelectionMoved;

  const factory SaleEvent.lineQuantityChanged({
    required int index,
    required int quantity,
  }) = SaleLineQuantityChanged;

  const factory SaleEvent.lineChilledToggled(int index) =
      SaleLineChilledToggled;

  /// The empties handed over for line [index], per returnable (BR-33).
  const factory SaleEvent.lineExchangeChanged({
    required int index,
    required Map<String, int> exchanged,
  }) = SaleLineExchangeChanged;

  const factory SaleEvent.lineRemoved(int index) = SaleLineRemoved;

  /// "Darlo de alta" on the unknown-code notice (BR-93).
  const factory SaleEvent.quickAddRequested() = SaleQuickAddRequested;

  /// Back from quick add, opened for an unknown [barcode] (BR-93). [saved]
  /// says whether a product was created.
  const factory SaleEvent.quickAddReturned({
    required String barcode,
    required int quantity,
    required bool saved,
  }) = SaleQuickAddReturned;

  /// Checkout was confirmed with these payments (BR-22). [change] is only
  /// shown, never stored.
  const factory SaleEvent.checkoutConfirmed({
    required List<SalePayment> payments,
    required int change,

    /// The Boleta she filled in for it, if any (BR-41).
    Boleta? boleta,

    /// Whose tab the tab part goes on, when there is one (BR-80).
    String? customerId,
  }) = SaleCheckoutConfirmed;

  /// Enter on a quantity that is not one: `0*`, `-3*`, or digits typed by
  /// hand before a scan (PR #10 review, B2). Said, never read as 1.
  const factory SaleEvent.typedQuantityRefused() = SaleTypedQuantityRefused;

  const factory SaleEvent.messageDismissed() = SaleMessageDismissed;
}
