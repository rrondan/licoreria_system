part of 'purchase_bloc.dart';

@freezed
sealed class PurchaseEvent with _$PurchaseEvent {
  /// The tab opened: read the catalog, and who may authorize.
  const factory PurchaseEvent.started() = PurchaseStarted;

  const factory PurchaseEvent.catalogUpdated(List<PurchasableProduct> catalog) =
      PurchaseCatalogUpdated;

  /// The catalog could not be read. The bloc chooses the text.
  const factory PurchaseEvent.loadFailed() = PurchaseLoadFailed;

  /// The administrator typed on the authorization panel (BR-115).
  const factory PurchaseEvent.pinChanged(String pin) = PurchasePinChanged;

  /// "Autorizar".
  const factory PurchaseEvent.authorizationRequested() =
      PurchaseAuthorizationRequested;

  /// The text in the search field changed (BR-08).
  const factory PurchaseEvent.queryChanged(String query) = PurchaseQueryChanged;

  /// Up or down in the name results.
  const factory PurchaseEvent.resultHighlightMoved(int delta) =
      PurchaseResultHighlightMoved;

  /// Enter in the search field, or a scan: a code is looked up, a name adds
  /// the highlighted result (BR-03).
  const factory PurchaseEvent.querySubmitted() = PurchaseQuerySubmitted;

  /// A product clicked in the name results.
  const factory PurchaseEvent.resultPicked(String productId) =
      PurchaseResultPicked;

  const factory PurchaseEvent.linePackagingChosen({
    required int key,
    required String packagingId,
  }) = PurchaseLinePackagingChosen;

  const factory PurchaseEvent.linePacksChanged({
    required int key,
    required String text,
  }) = PurchaseLinePacksChanged;

  const factory PurchaseEvent.lineCostChanged({
    required int key,
    required String text,
  }) = PurchaseLineCostChanged;

  const factory PurchaseEvent.lineRemoved(int key) = PurchaseLineRemoved;

  const factory PurchaseEvent.documentTypeChanged(PurchaseDocumentType type) =
      PurchaseDocumentTypeChanged;

  const factory PurchaseEvent.documentNumberChanged(String number) =
      PurchaseDocumentNumberChanged;

  /// The suppliers changed in the table (ADR-0022).
  const factory PurchaseEvent.suppliersUpdated(List<Supplier> suppliers) =
      PurchaseSuppliersUpdated;

  /// The suppliers could not be read. The purchase goes on without one.
  const factory PurchaseEvent.suppliersLoadFailed() =
      PurchaseSuppliersLoadFailed;

  /// A supplier chosen on "Proveedor", or null for "Sin proveedor" (BR-127).
  const factory PurchaseEvent.supplierChosen(String? supplierId) =
      PurchaseSupplierChosen;

  /// "Guardar" on the "Nuevo proveedor" dialog of the purchase: what she
  /// typed, as she typed it (BR-127).
  const factory PurchaseEvent.supplierSubmitted({
    required String name,
    required String ruc,
    required String phone,
    required String notes,
  }) = PurchaseSupplierSubmitted;

  /// She typed in a row's "Entregados" (BR-33), as she typed it: an empty
  /// field counts as 0.
  const factory PurchaseEvent.handedCountChanged({
    required String returnableProductId,
    required String text,
  }) = PurchaseHandedCountChanged;

  /// "Entregué todos": every row back to following "Llegaron".
  const factory PurchaseEvent.allHandedChosen() = PurchaseAllHandedChosen;

  /// "No entregué ninguno": every row at 0.
  const factory PurchaseEvent.noneHandedChosen() = PurchaseNoneHandedChosen;

  /// "Registrar compra".
  const factory PurchaseEvent.recordRequested() = PurchaseRecordRequested;

  /// "Descartar compra", confirmed when it had lines.
  const factory PurchaseEvent.discarded() = PurchaseDiscarded;

  /// "Nueva compra", on the summary.
  const factory PurchaseEvent.newPurchaseStarted() = PurchaseNewPurchaseStarted;
}
