/// Every piece of text the catalog shows — ADR-0012, rule 2.
///
/// English identifiers, Spanish values. Rule 4 is the one that gets broken in
/// practice — the reference project left 19 literals in `presentation/` including
/// five in a screen whose strings class already existed — so the rule here is
/// absolute: **no visible literal outside this file**, placeholders included.
abstract final class CatalogStrings {
  static const String pageTitle = 'Catálogo';

  static const String searchHint = 'Buscar por nombre o escanear código';

  /// Shown inside the field, so the shopkeeper knows Enter does something
  /// different from typing. It is also how the scanner behaves: it types the code
  /// and presses Enter (BR-92).
  static const String barcodeHint = 'Enter busca por código de barras exacto';

  static const String loading = 'Cargando el catálogo…';

  static const String emptyCatalog =
      'Todavía no hay productos. Se cargan en la sesión de alta del catálogo.';

  /// `{term}` is replaced with what she typed.
  static const String emptySearch = 'Ningún producto coincide con "{term}".';

  /// A chip whose slice is empty, with nothing typed: "Por reponer" when
  /// nothing needs restocking is good news, not a failed search.
  static const String emptyFilter = 'No hay productos en este filtro.';

  /// `{barcode}` is replaced with the code that was scanned.
  static const String barcodeNotFound =
      'Ningún producto tiene el código {barcode}.';

  static const String barcodeFound = 'Producto encontrado por código.';

  /// Above the empty filter result when what she typed is barcode-shaped and
  /// Enter was not pressed. `{barcode}` is replaced with the typed digits.
  static const String typedBarcodeCreatable =
      'Si {barcode} es un código de barras, puedes crear el producto con él.';

  static const String clearSearch = 'Limpiar búsqueda';

  static const String categoryValidationNameRequired =
      'Escribe el nombre de la categoría.';

  // ------------------------------------------------------------- Product row

  static const String stockLabel = 'Stock';

  /// The unit stock is carried in. Never packs — BR-01.
  static const String baseUnits = 'unidades';

  static const String outOfStock = 'Sin stock';

  static const String belowReorderLevel = 'Bajo el mínimo';

  /// Negative stock is information, not an error to hide (BR-23).
  static const String negativeStock = 'Stock negativo';

  static const String inactive = 'Inactivo';

  /// BR-114: a product the assistant created that the administrator has not
  /// saved yet.
  static const String pendingReview = 'Por revisar';

  static const String returnable = 'Envase';

  static const String chillable = 'Permite frío';

  // ------------------------------------------------------------- Table
  //
  // Column headers are written in capitals here rather than transformed by
  // the style, so a screen reader reads the word (ADR-0038).

  static const String columnProduct = 'PRODUCTO';

  static const String columnCategory = 'CATEGORÍA';

  static const String columnStock = 'STOCK';

  static const String columnStatus = 'ESTADO';

  static const String columnUnitPrice = 'PRECIO UND';

  static const String columnAttributes = 'ATRIBUTOS';

  // ---------------------------------------------------------- Filter chips

  static const String filterAll = 'Todas';

  static const String filterRestock = 'Por reponer';

  static const String filterPendingReview = 'Por revisar';

  static const String filterInactive = 'Inactivos';

  /// `{label}` is the chip's name and `{count}` how many products it holds.
  static const String filterWithCount = '{label} · {count}';

  // ---------------------------------------------------------- Detail pane

  /// Shown in the side pane when the table is empty.
  static const String noProductSelected =
      'Elige un producto para ver su detalle.';

  /// `{barcode}` is the packaging's code, in the detail pane's packaging card.
  static const String barcodeValue = 'Código {barcode}';

  // --------------------------------------------------------- Packaging lines

  static const String packagingsLabel = 'Presentaciones';

  /// `{factor}` is replaced with the number of base units.
  static const String factorSuffix = '× {factor}';

  static const String noBarcode = 'Sin código';

  static const String purchaseOnly = 'Solo compra';

  static const String defaultPackaging = 'Por defecto';

  /// `{amount}` is replaced with the already-formatted surcharge.
  static const String chilledSurcharge = 'Helada +{amount}';

  static const String noPrice = 'Sin precio';

  // ------------------------------------------------------------ Navigation

  static const String newProduct = 'Nuevo producto';

  static const String manageCategories = 'Categorías';

  static const String bulkLoad = 'Carga masiva';

  static const String editProduct = 'Editar';

  static const String deactivateProduct = 'Desactivar';

  static const String reactivateProduct = 'Reactivar';

  // ------------------------------------------------------------- Stocktake

  /// The detail pane's button (BR-65).
  static const String countProduct = 'Contar';

  static const String stocktakeTitle = 'Contar stock';

  /// `{name}` is the product, `{count}` its stock in units (BR-01). The stock
  /// exit's dialog says it too.
  static const String stocktakeSubtitle =
      '{name} · Stock actual: {count} unidades';

  static const String countedUnitsLabel = 'Unidades contadas';

  /// The field of a pack the product is counted in. `{packaging}`, `{factor}`.
  static const String countablePackLabel = '{packaging} ({factor} u.)';

  /// The last field of a product counted in packs: the units outside any.
  static const String looseUnitsLabel = 'Unidades sueltas';

  /// `{count}` is what the packs and the loose units add up to (BR-01).
  static const String stocktakeTotal = 'Total: {count} unidades';

  /// `{count}` is how many units the count adds.
  static const String stocktakeDifferenceUp = 'Diferencia: +{count}';

  /// `{count}` is how many units the count takes away.
  static const String stocktakeDifferenceDown = 'Diferencia: -{count}';

  static const String stocktakeDifferenceNone = 'Sin diferencia';

  static const String cancelStocktake = 'Cancelar';

  static const String saveStocktake = 'Guardar';

  /// The notice after a count: `{name}` is the product, `{count}` its stock.
  static const String stocktakeSaved = 'Stock de {name}: {count} unidades.';

  /// The notice after a count that matched the stock, so nothing was recorded.
  static const String stocktakeUnchanged =
      'Sin diferencia: {name} sigue con {count} unidades.';

  /// The refusal behind the hidden button: only active products are counted.
  static const String stocktakeInactive =
      'No se puede contar un producto inactivo.';

  // ------------------------------------------------------------ Stock exit

  /// The detail pane's button and the dialog's title (BR-62).
  static const String recordStockExit = 'Registrar salida';

  static const String stockExitTypeLabel = 'Tipo de salida';

  // Under the type: what the chosen one means.

  static const String stockExitShrinkageHelp =
      'Se rompió, venció o lo robaron.';

  static const String stockExitOwnUseHelp =
      'Lo consumiste tú o tu familia. No entra dinero.';

  static const String stockExitExternalWithdrawalHelp =
      'Se lo llevó otra persona, fuera del mostrador.';

  static const String stockExitUnitsLabel = 'Unidades que salen';

  /// `{count}` is the stock the exit leaves.
  static const String stockExitStockAfter = 'Stock después: {count} unidades';

  /// BR-23: it warns, and never blocks. `{count}` is negative.
  static const String stockExitOverStock =
      'Sale más de lo que hay: el stock quedará en {count}.';

  static const String stockExitReasonLabel = 'Motivo';

  static const String stockExitShrinkageReasonHint =
      'Por ejemplo: se rompió al acomodar';

  static const String stockExitOwnUseReasonHint =
      'Por ejemplo: almuerzo familiar';

  static const String stockExitExternalWithdrawalReasonHint =
      'Por ejemplo: para la fiesta del vecino';

  /// BR-63: only cash enters the drawer.
  static const String stockExitAmountLabel =
      'Cobrado en efectivo (S/, opcional)';

  static const String cancelStockExit = 'Cancelar';

  static const String saveStockExit = 'Guardar';

  /// The notice after an exit: `{name}` is the product, `{count}` its stock.
  static const String stockExitSaved =
      'Salida registrada. Stock de {name}: {count} unidades.';

  /// Added to [stockExitSaved] when an external withdrawal was paid.
  static const String stockExitCashIn = 'Entraron {amount} a la caja.';

  /// BR-20: what was paid needs a session to go into.
  static const String stockExitNoOpenSession =
      'No hay una caja abierta para anotar el cobro. Ábrela, o deja el monto '
      'vacío.';

  /// BR-76.
  static const String stockExitEarlierDaySession =
      'La caja abierta es de un día anterior. Ciérrala primero, o deja el '
      'monto vacío.';

  /// BR-128: what was paid needs a license, as a sale does.
  static const String stockExitLicenseMissing =
      'Falta una licencia vigente para anotar el cobro. Cárgala, o deja el '
      'monto vacío.';
  static const String stockExitClockBehind =
      'La fecha de la computadora está atrasada. Corrígela para anotar el '
      'cobro, o deja el monto vacío.';
  static const String stockExitLicenseUnreadable =
      'No se pudo leer la licencia. Deja el monto vacío, o vuelve a abrir el '
      'programa.';

  /// Only active products have exits, as only those are counted.
  static const String stockExitInactive =
      'No se puede registrar una salida de un producto inactivo.';

  // ------------------------------------------------------------ Product form

  static const String editProductTitle = 'Editar producto';

  /// Asked before leaving "Editar producto" drops what was not saved (D45.3):
  /// by the back arrow, or by closing the program.
  static const String leaveProductFormQuestion =
      '¿Salir sin guardar? Se pierden los cambios de este producto.';
  static const String leaveProductFormConfirm = 'Salir sin guardar';
  static const String leaveProductFormBack = 'Volver';

  /// Asked before "Alta rápida" drops what was typed (D50.1): by the back
  /// arrow, "Cancelar", closing the program and the dark bar.
  static const String leaveQuickAddQuestion =
      '¿Salir sin guardar? Se pierde este producto.';
  static const String leaveQuickAddConfirm = 'Salir sin guardar';
  static const String leaveQuickAddBack = 'Volver';

  static const String nameLabel = 'Nombre';

  static const String categoryLabel = 'Categoría';

  static const String reorderLevelLabel = 'Stock mínimo';

  /// The form's field, which says the unit because the jabas beside it on
  /// the same screen could suggest otherwise (BR-01).
  static const String reorderLevelFieldLabel = 'Stock mínimo (en unidades)';

  /// Under the product's fields, where the packagings table starts beside it.
  static const String stockInUnitsHelp =
      'El stock se lleva siempre en unidades. Las jabas y cajas son formas de '
      'vender o comprar esas unidades.';

  /// An empty price or surcharge cell — "nothing here", as opposed to S/ 0.00.
  static const String noValue = '—';

  static const String isReturnableLabel = 'Es un envase';

  /// Under the switch: the empty container itself, charged as a deposit
  /// (BR-30), never the drink that comes in it.
  static const String isReturnableHelp =
      'Solo para botellas o jabas vacías que se cobran como depósito.';

  static const String isChillableLabel = 'Permite frío';

  static const String saveProduct = 'Guardar';

  static const String productSaved = 'Producto guardado.';

  /// D6.1 confirmation, decided 2026-12-09 — shown when she saves an envase
  /// un-flagged as returnable while other packagings still link it.
  static const String unlinkConfirmTitleOne =
      'Este envase está enlazado a 1 presentación';

  /// `{count}` is replaced with how many packagings link the envase (≥ 2).
  static const String unlinkConfirmTitleMany =
      'Este envase está enlazado a {count} presentaciones';

  static const String unlinkConfirmMessage =
      'Si lo desmarcas como envase, se quitarán esos enlaces y esas '
      'presentaciones dejarán de cobrar su depósito. ¿Deseas continuar?';

  static const String unlinkConfirmAction = 'Sí, quitar enlaces';

  /// The value a new product's base packaging is named, before she renames it.
  static const String defaultPackagingName = 'Unidad';

  // ----------------------------------------------------- Packagings section

  static const String addPackaging = 'Agregar presentación';

  static const String basePackagingBadge = 'Base';

  /// Shown next to the factor-1 packaging — INV-02 forbids removing it or
  /// changing its factor from this form.
  static const String basePackagingHint =
      'La presentación base no se puede eliminar ni cambiar su factor.';

  static const String newPackagingTitle = 'Nueva presentación';

  static const String editPackagingTitle = 'Editar presentación';

  static const String packagingNameLabel = 'Nombre';

  static const String factorLabel = 'Factor (unidades base)';

  static const String barcodeLabel = 'Código de barras';

  static const String priceLabel = 'Precio';

  static const String chilledSurchargeLabel = 'Recargo por frío';

  static const String typeLabel = 'Tipo';

  static const String typePurchase = 'Solo compra';

  static const String typeSale = 'Solo venta';

  static const String typeBoth = 'Compra y venta';

  static const String isDefaultPackagingLabel = 'Presentación por defecto';

  static const String savePackaging = 'Guardar presentación';

  static const String isActivePackagingLabel = 'Presentación activa';

  /// Under the switch: what switching it off does (`packagings.is_active`).
  static const String isActivePackagingHelp =
      'Si la desactivas, deja de ofrecerse al vender; su historial se conserva.';

  /// Under the base packaging's disabled switch — INV-02.
  static const String basePackagingAlwaysActive =
      'La presentación base siempre está activa.';

  /// A packaging's pill: "presentación" is feminine, unlike a product.
  static const String inactivePackaging = 'Inactiva';

  // --------------------------------------------------- Returnable links

  static const String returnablesSectionTitle = 'Envases que incluye';

  static const String addReturnableLink = 'Agregar envase';

  static const String returnableProductLabel = 'Envase';

  static const String returnableQuantityLabel = 'Cantidad';

  /// One link, as a chip: `{name}` is the envase, `{quantity}` how many of it
  /// the packaging carries — "Botella 650ml retornable × 12".
  static const String returnableLinkChip = '{name} × {quantity}';

  // ------------------------------------------------------- Packagings table

  static const String columnName = 'NOMBRE';

  static const String columnFactor = 'FACTOR';

  static const String columnBarcode = 'CÓDIGO DE BARRAS';

  static const String columnPrice = 'PRECIO';

  static const String columnChilledSurcharge = 'RECARGO FRÍO';

  static const String columnType = 'TIPO';

  static const String columnDefault = 'POR DEFECTO';

  // Field errors, written under each field (ADR-0039). The four
  // `validation…Required/Invalid` of name, category, price and surcharge are
  // with quick add below, where they started; every catalog form uses them.

  static const String validationFactorInvalid =
      'El factor es un número entero, 1 o más.';

  static const String validationReorderLevelInvalid =
      'Escribe un número entero, 0 o más.';

  static const String validationReturnableQuantityInvalid =
      'Escribe una cantidad entera, 1 o más.';

  /// BR-65: the stocktake's field, and the use case's refusal.
  static const String validationCountInvalid =
      'Escribe cuántas unidades hay, de 0 a 99,999.';

  /// BR-65: a count in packs with every field empty.
  static const String validationCountEmpty =
      'Escribe cuánto hay. Si no hay nada, escribe 0.';

  /// BR-65: what a count in packs adds up to, over the use case's limit.
  static const String stocktakeOverLimit =
      'El total pasa de 99,999 unidades. Revisa lo que escribiste.';

  static const String validationExitTypeRequired = 'Elige el tipo de salida.';

  /// BR-62: the exit's field, and the use case's refusal.
  static const String validationExitUnitsInvalid =
      'Escribe cuántas unidades salen, de 1 a 99,999.';

  /// BR-62: the exit's field, the use case and the transaction.
  static const String validationExitReasonRequired =
      'Escribe el motivo de la salida.';

  static const String validationExitAmountInvalid =
      'Escribe un monto válido, por ejemplo 12.50 o 1,526.50.';

  /// BR-63: the exit's field, and the use case's refusal. Empty is how she says
  /// that nothing was paid.
  static const String validationExitAmountZero =
      'Escribe cuánto te pagaron, o deja el monto vacío.';

  static const String validationPriceRequiredForSale =
      'Las presentaciones de venta necesitan un precio.';

  // ---------------------------------------------------------------- Validation
  //
  // Consumed by SaveProductUseCase (ADR-0004, rule 2). Each names its `INV-XX`
  // as `AppError.code`, so a log line says which invariant rejected the form.

  static const String validationMissingBasePackaging =
      'El producto necesita una presentación base (factor 1).';

  static const String validationExactlyOneDefault =
      'Debe haber exactamente una presentación activa marcada por defecto.';

  static const String validationSurchargeNeedsChillable =
      'Solo un producto que permite frío puede tener recargo por frío.';

  static const String validationReturnableNeedsDeposit =
      'Un envase necesita precio en su presentación base: ese precio es el '
      'depósito.';

  /// INV-08's code half, checked by the repository against a live query — not
  /// by `SaveProductUseCase`, which never loads the linked product.
  static const String validationReturnableLinkNotReturnable =
      'El producto enlazado como envase no está marcado como envase.';

  /// Deactivating the product's only remaining active packaging would leave it
  /// with nothing to sell — a state INV-02's spirit forbids even though
  /// `is_active` has no `CHECK` of its own.
  static const String validationCannotDeactivateLastPackaging =
      'No se puede desactivar la única presentación activa del producto.';

  /// Defensive: reachable only if the caller passes an id the catalog no
  /// longer has, which the UI never should — the list it acts on comes from
  /// the same stream this would contradict.
  static const String packagingNotFound = 'No se encontró la presentación.';

  /// Defensive too: a product deleted, or never there, when it is counted or an
  /// exit of it is recorded.
  static const String productNotFound = 'No se encontró el producto.';

  // ------------------------------------------------------------ Categories

  static const String categoriesTitle = 'Categorías';

  static const String newCategory = 'Nueva categoría';

  static const String categoryNameLabel = 'Nombre';

  static const String renameCategory = 'Renombrar';

  static const String saveCategory = 'Guardar';

  static const String categorySaved = 'Categoría guardada.';

  static const String reorderCategoriesHint = 'Arrastra para reordenar.';

  static const String emptyCategories = 'Todavía no hay categorías.';

  static const String newCategoryHint = 'Ejemplo: Pisco';

  static const String categoryCountOne = '1 categoría';

  /// `{count}` is how many categories there are (≠ 1).
  static const String categoryCountMany = '{count} categorías';

  static const String productCountOne = '1 producto';

  /// `{count}` is how many products the category holds (≠ 1).
  static const String productCountMany = '{count} productos';

  // ------------------------------------------------------------- Quick add

  static const String quickAddTitle = 'Alta rápida';

  /// Shown once, above the barcode field, so she knows why the form opened.
  static const String quickAddIntro =
      'Este código no está en el catálogo. Complétalo para agregarlo.';

  static const String quickAddBarcodeLabel = 'Código escaneado';

  static const String quickAddPriceLabel = 'Precio';

  static const String quickAddSaved = 'Producto agregado.';

  /// Beside the quick-add form: why it asks so little.
  static const String quickAddHelp =
      'Solo se pide lo mínimo para vender. Las presentaciones, el stock mínimo '
      'y los envases se completan después en el catálogo.';

  static const String validationNameRequired = 'Escribe un nombre.';

  static const String validationCategoryRequired = 'Elige una categoría.';

  static const String validationPriceInvalid =
      'Escribe un precio válido, por ejemplo 12.50 o 1,526.50.';

  static const String validationSurchargeInvalid =
      'Escribe un recargo válido, por ejemplo 12.50 o 1,526.50.';

  /// `{name}` is replaced with the product that already owns this barcode.
  /// Shown instead of the raw persistence-duplicate message so she can tell
  /// "genuinely someone else's code" from "I just undid this and rescanned
  /// it" — the second case does not reach this message at all; it reactivates
  /// instead (2026-08-16 decision).
  static const String quickAddBarcodeAlreadyActive =
      'Ese código ya pertenece a «{name}». Edítalo desde el catálogo.';

  // ---------------------------------------------------------------- Bulk load

  static const String bulkLoadTitle = 'Carga masiva';

  /// `{count}` is replaced with how many products this session has added;
  /// [bulkLoadCounterOne] is the text for exactly one.
  static const String bulkLoadCounter =
      '{count} productos agregados en esta sesión';
  static const String bulkLoadCounterOne = '1 producto agregado en esta sesión';

  /// Marks a field whose value was carried over from the previous product
  /// rather than typed for this one — 2026-08-16 decision: an inherited
  /// default must look different from one she entered herself.
  static const String bulkLoadInheritedBadge = 'Heredado';

  /// After the "Heredado" pill, under the form, whenever a value is inherited.
  static const String bulkLoadInheritedHelp =
      'viene del producto anterior. Revísalo; lo que escribas tú se ve normal.';

  /// `{number}` is the entry's position in this session: "Producto 13".
  static const String bulkLoadEntryTitle = 'Producto {number}';

  static const String bulkLoadEntryHint =
      'Escanea o escribe el código del siguiente';

  static const String bulkLoadSubmit = 'Guardar y seguir';

  static const String bulkLoadSessionTitle = 'Agregados en esta sesión';

  /// On the newest row of the session list — the one "Deshacer último" undoes.
  static const String bulkLoadLatest = 'Último';

  static const String bulkLoadSessionEmpty =
      'Lo que guardes aparecerá aquí, el más reciente arriba.';

  static const String bulkLoadUndo = 'Deshacer último';

  static const String bulkLoadUndone =
      'Se deshizo el último producto agregado.';

  static const String bulkLoadExit = 'Salir';

  static const String bulkLoadExitConfirmTitle = '¿Salir de la carga masiva?';

  static const String bulkLoadExitConfirmMessage =
      'Hay un producto sin guardar. Se perderá si sales ahora.';

  // ------------------------------------------------------------------ Router

  static const String routeNotFoundTitle = 'Página no encontrada';

  static const String routeNotFoundMessage = 'La ruta solicitada no existe.';

  static const String goToCatalog = 'Ir al catálogo';
}
