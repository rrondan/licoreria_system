/// Every user-facing text of the sales feature — prohibition 7. Spanish, as the
/// shopkeeper reads it; `{name}` placeholders go through `AppStrings.replace`
/// (or `String.replaceAll` from `domain/`, which cannot import it).
///
/// The screen's texts follow the 2026-12-10 redesign (the design canvas's
/// "Propuesta" page).
abstract final class SalesStrings {
  /// A figure that cannot be worked out from what is typed.
  static const String noValue = '—';

  // ------------------------------------------------------------------ Screen
  static const String searchLabel = 'Código o nombre';
  static const String searchHint = 'Escanea o escribe el nombre';
  static const String emptyCartTitle = 'Listo para el siguiente cliente';
  static const String emptyCartHelp =
      'Escanea un producto o escribe su nombre.';

  /// `{query}`.
  static const String noResults = 'Ningún producto coincide con «{query}».';
  static const String loadFailed =
      'No se pudo leer el catálogo. Sal de la venta y vuelve a entrar.';

  /// "Cambiar usuario", or closing the program, with products in the cart
  /// (BR-111). `{n}`: how many
  /// lines, two or more.
  static const String discardQuestion =
      '¿Descartar esta venta? Se pierden sus {n} líneas.';

  /// [discardQuestion] for a cart of one line.
  static const String discardQuestionOne =
      '¿Descartar esta venta? Se pierde su línea.';
  static const String discardConfirm = 'Descartar';
  static const String discardBack = 'Volver';

  /// The quantity typed before the code (`6*`), shown inside the field.
  /// `{count}`.
  static const String quantityChip = 'Cantidad: {count}';

  // ---------------------------------------------------------- Hints and keys
  static const String hintAdd = 'agrega';
  static const String hintQuantity = 'antes del código vende 6';
  static const String hintLine = 'elige línea';
  static const String hintAllKeys = 'todas las teclas';
  static const String hintResult = 'elige resultado';
  static const String hintAddHighlighted = 'agrega el resaltado';

  static const String keyEnter = 'Enter';
  static const String keyEsc = 'Esc';
  static const String keyTab = 'Tab';
  static const String keyUp = '↑';
  static const String keyDown = '↓';
  static const String keyPlus = '+';
  static const String keyMinus = '−';
  static const String keyQuantity = '6*';
  static const String keyF1 = 'F1';
  static const String keyF2 = 'F2';
  static const String keyF3 = 'F3';
  static const String keyF4 = 'F4';
  static const String keyF5 = 'F5';
  static const String keyF6 = 'F6';
  static const String keyF7 = 'F7';
  static const String keyF8 = 'F8';
  static const String keyF9 = 'F9';
  static const String keyF12 = 'F12';
  static const String keyDelete = 'Supr';

  // ------------------------------------------------------------ Name results

  /// `{count}`, `{query}`.
  static const String resultsCount =
      '{count} resultados para «{query}» · la presentación por defecto va '
      'primero';

  /// `{query}`.
  static const String resultsCountOne =
      '1 resultado para «{query}» · la presentación por defecto va primero';

  /// After the Enter key. `{count}`.
  static const String resultsAdd = 'agrega {count}';
  static const String resultsClose = 'cierra';
  static const String defaultBadge = 'Por defecto';

  /// A product's stock in base units. `{count}`.
  static const String stockUnits = '{count} und';

  // ------------------------------------------------------ Unknown code (BR-93)

  /// `{barcode}`.
  static const String unknownCodeLead = 'No encontramos el código {barcode}.';
  static const String unknownCodeRest = ' Puede ser un producto nuevo.';
  static const String createProduct = 'Darlo de alta';

  // ------------------------------------------------------------------- Cart
  static const String columnProduct = 'PRODUCTO';
  static const String columnQuantity = 'CANT.';
  static const String columnPrice = 'PRECIO';
  static const String columnSubtotal = 'SUBTOTAL';

  /// BR-16: the surcharge per packaging. `{amount}`.
  static const String chilledBadge = 'Helada +{amount}';

  /// BR-23, never blocking. `{stock}`.
  static const String stockLeft = 'Quedan {stock} · se vende igual';
  static const String stockNone = 'Sin stock · se vende igual';

  /// `{stock}`: how far below zero, without its sign; the template carries a
  /// typographic minus, as the design writes it.
  static const String stockNegative = 'Stock −{stock} · revisa el inventario';

  /// PR #10 review, B1: the packaging stopped being sold while it was in
  /// the cart. Blocks checkout until the line is removed.
  static const String lineUnavailable = 'Ya no se vende · quítalo';

  /// BR-33, "trae **8** de 12". `{carried}`.
  static const String bringsPrefix = 'trae ';
  static const String bringsOf = ' de {carried}';

  /// `{count}`, `{amount}`.
  static const String depositsCharged = '{count} depósitos · {amount}';

  /// `{amount}`.
  static const String depositsChargedOne = '1 depósito · {amount}';
  static const String returnsAll = 'Devuelve todo';

  // The keys under the selected line.
  static const String barQuantity = 'Cantidad';
  static const String barTypeQuantity = 'Escribir cantidad';
  static const String barChill = 'Helada';
  static const String barUnchill = 'Quitar helada';
  static const String barEmpties = 'Envases';
  static const String barRemove = 'Quitar';

  // ---------------------------------------------------------------- Summary
  static const String totalToCharge = 'Total a cobrar';
  static const String total = 'Total';
  static const String merchandise = 'Productos';
  static const String noProducts = 'Sin productos';

  /// `{lines}`, `{units}`, with their singular forms.
  static const String linesMany = '{lines} líneas';
  static const String linesOne = '1 línea';
  static const String unitsMany = '{units} unidades';
  static const String unitsOne = '1 unidad';

  /// BR-35, one per returnable type. `{name}`, `{count}`.
  static const String depositLine = 'Depósito {name} × {count}';
  static const String checkout = 'Cobrar';
  static const String checkoutOrEnter = 'o Enter con el campo vacío';

  // Why Cobrar is off: it always says.
  static const String reasonEmpty = 'Agrega un producto para cobrar.';
  static const String reasonNoSession =
      'Abre la caja para cobrar. El carrito no se pierde.';

  /// BR-128.
  static const String reasonNoLicense = 'Carga la licencia para cobrar.';
  static const String reasonClockBehind =
      'Corrige la fecha de la computadora para cobrar.';
  static const String reasonLicenseUnreadable = 'No se pudo leer la licencia.';

  static const String reasonUnavailable =
      'Quita lo que ya no se vende para cobrar.';

  /// `{when}`: [reasonYesterday] or [reasonOnDay]. Its period comes from
  /// `AppStrings.endSentence`, since "dic." already has one.
  static const String reasonEarlierDay = 'La caja abierta es {when}';
  static const String reasonEarlierDayRest = ' Ciérrala y abre la de hoy.';
  static const String reasonYesterday = 'de ayer';

  /// `{day}`.
  static const String reasonOnDay = 'del {day}';

  /// `{number}`.
  static const String lastSale = 'Venta N° {number} registrada';

  /// `{amount}`, `{method}`.
  static const String lastReceived = 'Recibió {amount} · {method}';

  /// `{amount}`: what went on the tab.
  static const String lastOnTab = 'Fiado: {amount}';

  // --------------------------------------------------------- License banner
  // BR-128. `{day}`: the last day covered, the last day of the grace, or the
  // date Windows shows.

  static const String noLicenseLead = 'Esta computadora no tiene licencia.';
  static const String noLicenseRest =
      ' Puedes armar la venta, pero para cobrar hay que cargar una.';
  static const String licenseExpiringLead = 'La licencia vence el {day}.';
  static const String licenseExpiringRest =
      ' Pide la renovación. No pierdes los días que quedan.';
  static const String licenseLastDayLead = 'La licencia vence hoy.';
  static const String licenseLastDayRest =
      ' Pide la renovación. Puedes vender hasta el {day}.';
  static const String licenseEndedLead = 'La licencia venció el {day}.';
  static const String licenseGraceRest =
      ' Puedes vender hasta el {day}. Pide la renovación.';
  static const String licenseExpiredRest =
      ' Para cobrar hay que cargar una nueva.';
  static const String clockBehindLead =
      'La fecha de esta computadora está atrasada: dice {day}.';
  static const String clockBehindRest = ' Corrígela en Windows para cobrar.';
  static const String licenseUnreadableRest =
      ' Cierra el programa y vuelve a abrirlo.';
  static const String seeLicense = 'Ver licencia';

  // --------------------------------------------------------- Session banner

  /// BR-20.
  static const String noOpenSessionLead = 'No hay caja abierta.';
  static const String noOpenSessionRest =
      ' Puedes armar la venta, pero para cobrar primero abre la caja.';

  /// BR-76. `{day}`.
  static const String earlierDayLead = 'La caja abierta es del {day}';
  static const String earlierDayRest =
      ' Ciérrala y abre la de hoy para poder cobrar.';
  static const String goToCash = 'Ir a caja';
  static const String dismiss = 'Cerrar';

  // ------------------------------------------------------- Keyboard help (F1)
  static const String keyboardTitle = 'Teclas de la venta';
  static const String helpEnter = 'Agregar, o cobrar si el campo está vacío';
  static const String helpQuantity = 'Antes del código: vende 6';
  static const String helpArrows = 'Elegir resultado o línea';
  static const String helpPlusMinus = 'Cantidad de la línea';
  static const String helpF2 = 'Helada';
  static const String helpF3 = 'Escribir la cantidad';
  static const String helpF4 = 'Envases que trae';
  static const String helpDelete = 'Quitar la línea';
  static const String helpEsc = 'Borrar el campo, o soltar la línea';
  static const String helpF12 = 'Cobrar';
  static const String helpF1 = 'Esta ayuda';

  // --------------------------------------------------------------- Checkout
  static const String checkoutTitle = 'Cobrar';

  /// The mixed payment, as a method label (the last sale, F9).
  static const String methodMixed = 'Mixto';
  static const String received = 'Recibido';
  static const String receivedHelp = 'Vacío = paga el monto exacto.';
  static const String exact = 'Exacto';
  static const String change = 'Vuelto';

  /// `{received}`, `{total}`.
  static const String changeFormula = '{received} − {total}';
  static const String missing = 'Falta';

  /// `{amount}`, `{method}`.
  static const String payWith = 'Cobra {amount} con {method}.';
  static const String confirmNote = 'Al confirmar se guarda la venta.';
  static const String confirmNoteMixed =
      'Al confirmar se guarda la venta con todos los montos.';

  /// `{amount}`, `{name}`.
  static const String confirmNoteTab =
      'Al confirmar, {amount} quedan en la cuenta de {name}.';
  static const String back = 'Volver';
  static const String confirmCheckout = 'Confirmar cobro';

  static const String mixedHelp =
      'pasa al siguiente monto · todos deben sumar el total';
  static const String mixedMissing = 'Falta asignar';
  static const String mixedOver = 'Te pasaste por';
  static const String mixedComplete = 'Completo';

  /// `{paid}`, `{total}`.
  static const String mixedProgress = 'Van {paid} de {total}';
  static const String mixedOverHelp =
      'Van {paid} de {total}. En Mixto no hay vuelto: baja un monto.';

  /// `{method}`.
  static const String fillRest = 'Poner lo que falta en {method}';

  /// `{total}`.
  static const String mustBalance =
      'Para confirmar, los montos tienen que sumar {total}.';

  // The tab at checkout (F9).
  static const String tabCustomerLabel = '¿A quién le fías?';
  static const String tabCustomerHint = 'Escribe el nombre';
  static const String tabPickHint = 'elige cliente';
  static const String tabChange = 'Cambiar cliente';

  /// BR-80: nobody is allowed a tab yet.
  static const String tabNoCustomers =
      'Todavía no hay clientes con fiado. El administrador los registra en '
      'Clientes.';

  /// `{query}`.
  static const String tabNoMatches =
      'Ningún cliente con fiado coincide con «{query}».';

  /// `{amount}`.
  static const String tabOwes = 'Debe {amount}';
  static const String tabOwesNothing = 'No debe nada';

  /// BR-83. `{amount}`.
  static const String tabInFavour = 'Tiene {amount} a su favor';

  /// `{amount}`: with this sale on it.
  static const String tabWillOwe = 'Con esta venta deberá {amount}';
  static const String tabWillOweNothing = 'Con esta venta queda sin deuda';

  /// `{amount}`: what is left in their favour (BR-83).
  static const String tabWillBeInFavour =
      'Con esta venta le quedan {amount} a su favor';

  /// BR-82, never blocking. `{limit}`.
  static const String tabOverLimit =
      'Pasa su límite de {limit}. Puedes fiarle igual.';
  static const String tabPickToConfirm = 'Elige un cliente para confirmar.';

  static const String cancel = 'Cancelar';
  static const String amountInvalid =
      'Escribe un monto válido, por ejemplo 12.50 o 1,526.50.';
  static const String receivedTooLow = 'El monto recibido no alcanza.';

  // --------------------------------------------------- Quantity and exchange
  static const String quantityTitle = 'Cantidad';
  static const String quantityLabel = 'Cantidad';
  static const String exchangeTitle = 'Envases que trae';

  /// `{product}`, `{packaging}`, `{quantity}`.
  static const String exchangeSubtitle = '{product} · {packaging} × {quantity}';

  /// `{carried}`.
  static const String ofCarried = 'de {carried}';

  /// `{count}`, `{amount}`.
  static const String chargedDeposits =
      'Se cobran {count} depósitos · {amount}';

  /// `{amount}`.
  static const String chargedDepositsOne = 'Se cobra 1 depósito · {amount}';
  static const String returnsAllNoDeposit =
      'Devuelve todo · no se cobra depósito';
  static const String legendBrings = 'lo trae';
  static const String legendCharged = 'se cobra depósito';
  static const String legendKeys = 'cambia de envase · escribe el número';
  static const String exchangeAll = 'Trae todos';
  static const String exchangeNone = 'No trae ninguno';
  static const String increase = 'Uno más';
  static const String decrease = 'Uno menos';
  static const String accept = 'Aceptar';

  // ------------------------------------------------------------- Validation
  static const String signInRequired = 'Inicia sesión para registrar la venta.';
  static const String cartEmpty = 'El carrito está vacío.';
  static const String quantityInvalid = 'La cantidad debe ser al menos 1.';

  /// PR #10 review, B2. `{max}`.
  static const String quantityTooLarge = 'La cantidad no puede pasar de {max}.';

  /// A typed quantity (`0*`, `-3*`, seven digits before a scan) refused on
  /// Enter rather than read as 1 (PR #10 review, B2 and suggestion 5).
  /// `{max}`.
  static const String typedQuantityInvalid =
      'La cantidad va de 1 a {max}. Corrígela y vuelve a dar Enter.';

  /// PR #10 review, B2. `{max}`.
  static const String totalTooLarge =
      'El total pasa de {max}. Revisa las cantidades.';
  static const String exchangeTooMany =
      'No puede devolver más envases de los que lleva.';
  static const String paymentInvalid = 'Revisa los montos del cobro.';
  static const String paymentsDoNotBalance =
      'Los pagos no suman el total de la venta.';

  /// BR-04. `{barcode}`.
  static const String barcodeDuplicated =
      'El código {barcode} está en más de un producto. Pídele al '
      'administrador que lo corrija.';

  /// BR-128: no license, or one past its grace.
  static const String licenseMissing =
      'Falta una licencia vigente para vender. Cárgala en «Licencia», en el '
      'menú de tu nombre.';
  static const String licenseClockBehind =
      'La fecha de la computadora está atrasada. Corrígela en Windows para '
      'vender.';
  static const String licenseUnreadable =
      'No se pudo leer la licencia. Cierra el programa y vuelve a abrirlo.';

  // ------------------------------------------------------------- Datasource

  /// BR-20.
  static const String noOpenSession =
      'No hay caja abierta. Ábrela para poder vender.';

  /// BR-76.
  static const String earlierDaySession =
      'La caja abierta es de un día anterior. Ciérrala con su arqueo y abre '
      'la de hoy para vender.';

  /// PR #10 review, B1: deactivated, deleted or made purchase-only after it
  /// was added. `{name}`.
  static const String noLongerSold =
      '{name} ya no se vende. Quítalo del carrito para cobrar.';

  /// PR #10 review, B1: the price changed while she was charging. `{name}`.
  static const String priceChanged =
      'El precio de {name} acaba de cambiar. Revisa el total y vuelve a '
      'cobrar.';

  // ------------------------------------------------- Sales list (F7, tab)

  static const String listTitle = 'Ventas de la caja';

  /// `{total}`: revenue, voided sales left out (BR-102).
  static const String listOne = '1 venta · {total}';

  /// `{count}`, `{total}`.
  static const String listMany = '{count} ventas · {total}';
  static const String voidedOne = '1 anulada';

  /// `{count}`.
  static const String voidedMany = '{count} anuladas';
  static const String searchNumberLabel = 'Buscar por N° de venta';
  static const String noSalesYet = 'Todavía no hay ventas en esta caja.';

  /// `{query}`.
  static const String noSaleMatches = 'Ninguna venta tiene el N° {query}.';
  static const String listNoSessionTitle = 'No hay caja abierta';
  static const String listNoSessionHelp =
      'Aquí se listan las ventas de la caja abierta. Abre la caja en Caja '
      'para empezar a vender.';
  static const String pickSale = 'Elige una venta para ver su detalle.';

  /// `{number}`.
  static const String receiptNumber = 'N° {number}';

  /// `{number}`.
  static const String saleTitle = 'Venta N° {number}';

  /// `{time}`, `{name}`.
  static const String soldAtBy = 'Registrada a las {time} por {name}';
  static const String voidedChip = 'Anulada';

  /// `{time}`, `{name}`.
  static const String voidedAtBy = 'Anulada a las {time} por {name}';

  /// `{reason}`.
  static const String voidReasonShown = 'Motivo: {reason}';
  static const String depositBadge = 'Depósito';
  static const String detailPayments = 'Pagos';
  static const String voidAction = 'Anular venta';
  static const String reprintAction = 'Reimprimir ticket';

  /// `{number}`.
  static const String reprintQueued = 'Ticket N° {number} enviado a imprimir.';
  static const String cannotVoidOthers =
      'Solo puedes anular tus propias ventas. Pídeselo al administrador.';
  static const String cannotVoidEarlierDay =
      'Esta venta es de un día anterior y ya no se puede anular.';

  /// `{name}`: whose tab a sale went on.
  static const String saleCustomer = 'Fiado a {name}';

  // ------------------------------------------------------ Boleta (BR-41)

  /// Checkout, on the button that opens the fields.
  static const String boletaToggle = 'Anotar boleta';

  /// Checkout: the sale calls for one and none is being recorded. It does not
  /// stop her (decided 2026-12-11). `{amount}`.
  static const String boletaDue =
      'Venta de más de {amount}: corresponde darle boleta al cliente.';

  /// `{boleta}`.
  static const String boletaShown = 'Boleta {boleta}';

  /// `{boleta}`, `{id}`.
  static const String boletaShownWithId = 'Boleta {boleta} · DNI {id}';
  static const String boletaRecord = 'Anotar boleta';
  static const String boletaCorrect = 'Corregir boleta';
  static const String boletaRemove = 'Quitar boleta';

  /// Asked before taking one off in Ventas (BR-41). `{boleta}`, `{number}`.
  static const String boletaRemoveTitle =
      '¿Quitar la boleta {boleta} de la venta N° {number}?';
  static const String boletaRemoveHelp =
      'La venta quedará sin boleta. Puedes volver a anotarla mientras la caja '
      'siga abierta.';
  static const String boletaRemoveConfirm = 'Sí, quitarla';

  /// `{number}`.
  static const String boletaTitle = 'Boleta de la venta N° {number}';
  static const String boletaSave = 'Guardar';

  /// `{boleta}`, `{number}`.
  static const String boletaSaved =
      'Boleta {boleta} anotada en la venta N° {number}.';

  /// `{number}`.
  static const String boletaRemoved = 'La venta N° {number} quedó sin boleta.';
  static const String boletaOnlyOpenSession =
      'Solo se anota la boleta de una venta de la caja abierta.';
  static const String boletaNotOnVoided =
      'La venta está anulada: ya no se le anota boleta.';

  // -------------------------------------------------------- Void dialog

  /// `{number}`.
  static const String voidTitle = 'Anular venta N° {number}';
  static const String voidHelp =
      'La venta queda en la lista como anulada y su número no se vuelve a '
      'usar. Lo vendido regresa al stock.';
  static const String refundTitle = 'Devuelve al cliente';

  /// `{amount}`.
  static const String refundCash = '{amount} en efectivo, de la caja';

  /// `{amount}`, `{method}`: given back outside the system (decided
  /// 2026-12-11).
  static const String refundOther = '{amount} por {method}, fuera del sistema';

  /// BR-24, instead of money. Whoever paid it already owes nothing, so this
  /// does not say it comes off a debt.
  static const String tabTitle = 'Se quita del fiado';

  /// `{amount}`, `{name}`.
  static const String tabTakenBack = '{amount} de la cuenta de {name}';
  static const String tabTakenBackHelp = 'Si ya lo pagó, queda a su favor.';
  static const String voidReasonLabel = 'Motivo';
  static const String voidReasonHint = 'Por ejemplo: el cliente se arrepintió';

  /// As BR-77 for a withdrawal. `{expected}`, `{amount}`.
  static const String voidOverdrawWarning =
      'Según el sistema hay {expected} en caja. ¿Devolver {amount} igual? '
      'La diferencia saldrá en el arqueo.';
  static const String voidOverdrawConfirm = 'Anular igual';
  static const String voiding = 'Anulando…';

  /// `{number}`.
  static const String saleVoided = 'Venta N° {number} anulada.';

  // ------------------------------------------------- Void: use case, data

  /// INV-13.
  static const String voidReasonRequired = 'Escribe por qué se anula.';

  /// `{number}`.
  static const String alreadyVoided = 'La venta N° {number} ya está anulada.';
  static const String saleNotFound = 'No se encontró esa venta.';

  /// BR-24.
  static const String voidOnlyOpenSession =
      'Solo se anulan ventas de la caja abierta.';
}
