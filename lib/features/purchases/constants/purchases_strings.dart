/// Every user-facing string of the `purchases` feature — prohibition 7.
///
/// Spanish, because the shopkeeper reads it (CLAUDE.md, Language). The tab's
/// name lives in `AppStrings` with the other tabs'. A few texts mirror the
/// sale's or the cash session's on purpose — the amount, the duplicate code —
/// and are copied here, since a feature does not import another one.
abstract final class PurchasesStrings {
  // ------------------------------------------------------------------ Screen

  static const String title = 'Nueva compra';

  /// The products it can buy, or the active administrator, could not be read.
  /// Shown in place of the purchase or of the authorization panel.
  static const String loadFailed =
      'No se pudo leer el catálogo. Sal de Compras y vuelve a entrar.';

  /// Under the title, for an assistant the administrator authorized. `{name}`.
  static const String authorizedBy = 'Autorizada por {name}';

  // ----------------------------------------------------------- Authorization

  static const String authorizationPanel =
      'Registrar una compra necesita al administrador. Que escriba su PIN para '
      'autorizar esta compra.';

  /// `{name}`: the administrator's.
  static const String pinOf = 'PIN de {name}';

  static const String authorize = 'Autorizar';

  /// BR-115, refused by the use case or the transaction.
  static const String needsAdministrator =
      'Registrar una compra necesita al administrador.';

  // ---------------------------------------------------------------- Document

  static const String document = 'Documento';
  static const String documentNone = 'Sin documento';
  static const String documentInvoice = 'Factura';
  static const String documentBoleta = 'Boleta';
  static const String documentDeliveryNote = 'Guía de remisión';
  static const String documentNumber = 'Número';

  // --------------------------------------------------------------- Suppliers

  /// The picker's label on the purchase (BR-127).
  static const String supplier = 'Proveedor';

  /// The picker's first choice, how every purchase starts.
  static const String noSupplier = 'Sin proveedor';

  /// A choice of the picker for a supplier with a RUC. `{name}`, `{ruc}`.
  static const String supplierWithRuc = '{name} · RUC {ruc}';

  /// The button at the end of the title row, and the sub-screen's title.
  static const String suppliers = 'Proveedores';

  /// Beside the picker, or in place of the sub-screen's list.
  static const String suppliersLoadFailed =
      'No se pudieron leer los proveedores.';

  /// `{name}`: the supplier's.
  static const String supplierSaved = 'Proveedor {name} guardado.';

  /// Under the summary's title. `{name}`: as the transaction read it.
  static const String recordedSupplier = 'Proveedor: {name}';

  /// The sub-screen's count: of every supplier, not of those the search
  /// leaves.
  static const String supplierCountOne = '1 proveedor';
  static const String supplierCountMany = '{count} proveedores';

  /// The sub-screen's search, over the name only.
  static const String supplierSearchLabel = 'Buscar por nombre';

  /// The sub-screen, with no supplier yet.
  static const String noSuppliers =
      'Todavía no hay proveedores. Registra a quien te vende.';

  /// `{query}`: what she typed, trimmed.
  static const String noSupplierMatches =
      'Ningún proveedor coincide con «{query}».';

  /// A row's action: opens the supplier dialog on it.
  static const String editSupplierAction = 'Editar';

  /// A row's RUC or phone, when it has none.
  static const String noValue = '—';

  /// The button beside the picker and on the sub-screen, and the dialog's
  /// title for a new one.
  static const String newSupplier = 'Nuevo proveedor';
  static const String editSupplier = 'Editar proveedor';

  static const String supplierNameLabel = 'Nombre';
  static const String supplierRucLabel = 'RUC (opcional)';

  /// The store's form has its own: a feature does not import another.
  static const String rucHint = '11 dígitos';
  static const String supplierPhoneLabel = 'Teléfono (opcional)';
  static const String supplierNotesLabel = 'Nota (opcional)';
  static const String supplierNotesHint = 'Por ejemplo: trae los martes';
  static const String supplierSave = 'Guardar';
  static const String supplierSaving = 'Guardando…';

  /// BR-127.
  static const String supplierNameRequired = 'Escribe el nombre del proveedor.';

  /// BR-127. `{name}`: the other supplier's, as stored.
  static const String supplierNameTaken = 'Ya hay un proveedor llamado {name}.';

  /// BR-127. `{name}`: the other supplier's, as stored.
  static const String supplierRucTaken = 'Ese RUC ya es de {name}.';

  /// BR-127: the supplier chosen was deleted, or is not there, when the
  /// purchase records.
  static const String supplierGone =
      'Ese proveedor ya no está. Elige otro o «Sin proveedor».';

  // ------------------------------------------------------------------ Search

  static const String searchHint = 'Escanea una unidad o escribe el nombre';

  /// `{barcode}`.
  static const String barcodeUnknown =
      'El código {barcode} no está en el catálogo. Dalo de alta en Catálogo y '
      'vuelve a escanearlo.';

  /// BR-04. `{barcode}`.
  static const String barcodeDuplicated =
      'El código {barcode} está en más de un producto. Corrígelo en Catálogo.';

  /// `{product}`.
  static const String productInactive =
      '{product} está desactivado. Actívalo en Catálogo para comprarlo.';

  /// `{product}`.
  static const String noPurchasePackaging =
      '{product} no tiene un empaque de compra. Agrégalo en Catálogo.';

  static const String emptyPurchase =
      'Escanea una unidad del primer producto que llegó.';

  // ------------------------------------------------------------------- Lines

  static const String columnProduct = 'Producto';
  static const String columnPackaging = 'Empaque';
  static const String columnPacks = 'Empaques';
  static const String columnCostPerPack = 'Costo por empaque';
  static const String columnUnits = 'Unidades';
  static const String columnCostPerUnit = 'Costo por unidad';
  static const String columnSubtotal = 'Subtotal';

  /// A choice of the picker. `{packaging}`, `{factor}`.
  static const String packagingChoice = '{packaging} ({factor} u.)';

  static const String packagingRequired = 'Elige el empaque.';
  static const String packsRequired = 'Escribe cuántos empaques llegaron.';
  static const String packsTooMany = 'Hasta 999,999.';
  static const String costRequired = 'Escribe el costo del empaque.';

  /// BR-120. The same text the cash session and the sale show.
  static const String amountInvalid =
      'Escribe un monto válido, por ejemplo 12.50 o 1,526.50.';

  /// BR-61, before → after. `{before}`, `{after}`: amounts as
  /// `Money.format` writes them, S/ included.
  static const String costChange = 'Costo por unidad: {before} → {after}';

  /// With no valid line of the product: the current cost alone. `{before}`.
  static const String costNow = 'Costo por unidad: {before}';

  /// BR-66. `{packaging}`; `{price}` and `{cost}` as `Money.format` writes
  /// them.
  static const String priceUnderCost =
      '{packaging}: precio {price}, costo {cost}. Se vende bajo el costo.';

  static const String subtotalTooLarge = 'El subtotal pasa de S/ 999,999.99.';

  static const String removeLine = 'Quitar';

  // --------------------------------------------------------------- Empties

  /// The section of the empties handed to the supplier (BR-32), between the
  /// lines and the total.
  static const String handedTitle = 'Envases entregados al proveedor';
  static const String handedSubtitle =
      'Lo que llegó trae estos envases. Escribe cuántos vacíos le entregaste.';

  /// Every row back to following "Llegaron".
  static const String handedAll = 'Entregué todos';

  /// Every row at 0.
  static const String handedNone = 'No entregué ninguno';

  /// Beside a returnable's name: what the lines carry. `{count}`.
  static const String handedCarried = 'Llegaron: {count}';

  /// A row's field.
  static const String handedCount = 'Entregados';

  /// BR-33: a count over what the lines carry. `{count}`: "Llegaron".
  static const String handedOverCarried = 'No puedes entregar más de {count}.';

  /// BR-23: a warning, never a refusal. `{stock}`: what the store holds with
  /// this purchase's lines; `{after}`: what is left once handed.
  static const String handedOverStock =
      'Hay {stock} en la tienda. Quedará en {after}.';

  /// BR-06: the links of a packaging changed between the screen and the
  /// transaction, or the rows passed are not those the lines carry.
  static const String handedChanged =
      'Los envases de la compra cambiaron en el catálogo. Revisa la compra y '
      'vuelve a registrarla.';

  // ------------------------------------------------------------------- Total

  static const String total = 'Total';
  static const String compareWithDocument =
      'Compáralo con el documento del proveedor.';
  static const String totalTooLarge = 'El total pasa de S/ 999,999.99.';

  // ----------------------------------------------------------------- Actions

  static const String discard = 'Descartar compra';

  /// `{n}`: how many lines, two or more.
  static const String discardQuestion =
      '¿Descartar esta compra? Se pierden sus {n} líneas.';

  /// [discardQuestion] for a purchase of one line.
  static const String discardQuestionOne =
      '¿Descartar esta compra? Se pierde su línea.';
  static const String discardConfirm = 'Descartar';
  static const String discardBack = 'Volver';

  static const String record = 'Registrar compra';

  /// BR-06, refused in the transaction. `{product}`, `{packaging}`.
  static const String packagingChanged =
      '{product}: el empaque {packaging} cambió mientras escribías. Revisa la '
      'línea.';

  /// `{product}`, `{packaging}`.
  static const String packagingNotBought =
      '{product}: el empaque {packaging} ya no se puede comprar. Revisa la '
      'línea.';

  // ----------------------------------------------------------------- Summary

  /// `{total}`: an amount as Money.format writes it.
  static const String recorded = 'Compra registrada · {total}';

  /// `{product}`, `{before}`/`{after}` units, `{costBefore}`/`{costAfter}`
  /// as `Money.format` writes them.
  static const String recordedProduct =
      '{product}: {before} → {after} unidades · costo por unidad '
      '{costBefore} → {costAfter}';

  static const String recordedUnderCost = 'Se venden bajo el costo:';

  /// The block of the empties handed, after the products.
  static const String recordedHanded = 'Envases entregados';

  /// `{name}`: the returnable's; `{before}`/`{after}`: its stock.
  static const String recordedHandedRow = '{name}: {before} → {after} vacíos';

  static const String newPurchase = 'Nueva compra';
}
