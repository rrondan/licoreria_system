/// Every user-facing text of the cash feature — prohibition 7. Spanish, as the
/// shopkeeper reads it; `{name}` placeholders go through `AppStrings.replace`.
abstract final class CashStrings {
  // ------------------------------------------------------------------ Screen
  static const String sessionClosed = 'Caja cerrada';
  static const String sessionClosedHelp =
      'Abre la caja con el monto inicial para poder vender.';
  static const String sessionOpen = 'Caja abierta';
  static const String sessionFromEarlierDay = 'Caja de un día anterior';

  // On the shell's dark bar (ADR-0013, 2026-12-10).
  static const String barSessionToday = 'Caja abierta · hoy';
  static const String barNoSession = 'Sin caja abierta';
  static const String barYesterday = 'Caja de ayer';

  /// A session older than yesterday. `{day}`: "7 dic.".
  static const String barEarlierDay = 'Caja del {day}';
  static const String earlierDayHelp =
      'La caja del día anterior sigue abierta. Ciérrala con su arqueo antes '
      'de vender.';

  /// BR-76, a movement refused because the session is from an earlier day.
  static const String earlierDayRefused =
      'Esta caja es de un día anterior y ya no acepta movimientos. Ciérrala '
      'con su arqueo y abre la de hoy.';

  /// `{time}`, `{name}`.
  static const String openedBy = 'Abierta a las {time} por {name}';

  /// BR-76, a session from an earlier day. `{date}`, `{time}`, `{name}`.
  static const String openedOnBy = 'Abierta el {date} a las {time} por {name}';
  static const String openingFloat = 'Monto inicial';

  /// `{count}`: the sales that brought cash in.
  static const String cashSalesCount = 'Ventas en efectivo ({count})';
  static const String seeSales = 'Ver ventas';
  static const String deposits = 'Ingresos';

  /// What was paid in cash for goods handed out away from the counter (BR-63).
  static const String externalWithdrawals = 'Salidas externas';
  static const String withdrawals = 'Retiros';

  /// What customers paid of their tab in cash (BR-81).
  static const String tabPayments = 'Cobros de fiado';
  static const String voids = 'Anulaciones';
  static const String otherMovements = 'Otros movimientos';
  static const String expectedAmount = 'Monto esperado';
  static const String movementsTitle = 'Movimientos';

  /// What the list holds, and where each sale is instead (UX review,
  /// 2026-12-11).
  static const String movementsHelp =
      'Retiros, ingresos, salidas externas cobradas, cobros de fiado en '
      'efectivo y anulaciones. Cada venta se ve en la pestaña Ventas.';
  static const String noMovements =
      'Todavía no hay retiros, ingresos, salidas externas cobradas, cobros de '
      'fiado ni anulaciones.';

  // ----------------------------------------------------------------- Actions
  static const String openSession = 'Abrir caja';
  static const String closeSession = 'Cerrar caja';
  static const String recordWithdrawal = 'Retiro';
  static const String recordDeposit = 'Ingreso';
  static const String notNow = 'Ahora no';
  static const String cancel = 'Cancelar';
  static const String save = 'Guardar';
  static const String saving = 'Guardando…';
  static const String goToClose = 'Ir a cerrar';
  static const String reprintClose = 'Reimprimir último cierre';
  static const String closeReprintQueued = 'Cierre enviado a imprimir.';

  // ------------------------------------------------------------ Open dialog
  static const String openTitle = 'Abrir caja';
  static const String openHelp =
      '¿Con cuánto efectivo empieza la caja? Cuenta lo que hay en el cajón.';
  static const String openingFloatLabel = 'Monto inicial (S/)';
  static const String sessionOpened = 'Caja abierta.';

  // -------------------------------------------------------- Movement dialog
  static const String withdrawalTitle = 'Registrar retiro';
  static const String depositTitle = 'Registrar ingreso';
  static const String amountLabel = 'Monto (S/)';
  static const String reasonLabel = 'Motivo';
  static const String withdrawalReasonHint = 'Por ejemplo: pago al proveedor';
  static const String depositReasonHint = 'Por ejemplo: sencillo para cambio';
  static const String movementRecorded = 'Movimiento registrado.';

  /// BR-77. `{expected}`, `{amount}`.
  static const String overdrawWarning =
      'Según el sistema hay {expected} en caja. ¿Retirar {amount} igual? '
      'La diferencia saldrá en el arqueo.';
  static const String overdrawConfirm = 'Retirar igual';

  // ----------------------------------------------------------- Close dialog
  static const String closeTitle = 'Cerrar caja';
  static const String countedLabel = 'Monto contado (S/)';
  static const String countedHelp =
      'Cuenta el efectivo del cajón y escribe el total.';
  static const String variance = 'Diferencia';
  static const String balanced = 'Cuadra';
  static const String notesLabel = 'Nota (opcional)';
  static const String notesHint = 'Por ejemplo: faltó registrar un retiro';
  static const String sessionClosedNotice = 'Caja cerrada.';

  // BR-43, the sales with no Boleta (decided 2026-12-11).
  static const String undocumentedTitle = 'Ventas sin boleta';

  /// `{amount}`: the threshold. `{count}`.
  static const String undocumentedSmall = 'Hasta {amount} ({count})';
  static const String undocumentedLarge = 'De más de {amount} ({count})';
  static const String consolidatedHelp =
      'Las de hasta {amount} van juntas en una sola boleta del día.';
  static const String undocumentedLargeHelp =
      'A las de más de {amount} les corresponde una boleta cada una. Puedes '
      'anotarlas en Ventas antes de cerrar.';

  /// `{total}`.
  static const String consolidatedIssued =
      'Ya llené la boleta única por {total}';
  static const String nothingToConsolidate =
      'No hay ventas sin boleta para juntar en la boleta única.';

  /// BR-72, a count that does not balance. `{difference}`, `{expected}`,
  /// `{counted}`.
  static const String varianceShortWarning =
      'Faltan {difference}: el sistema esperaba {expected} y contaste '
      '{counted}. Revisa el conteo o cierra igual.';
  static const String varianceOverWarning =
      'Sobran {difference}: el sistema esperaba {expected} y contaste '
      '{counted}. Revisa el conteo o cierra igual.';
  static const String varianceConfirm = 'Cerrar igual';

  // ------------------------------------------------------- Movement labels
  static const String typeSale = 'Venta';
  static const String typeVoid = 'Anulación';

  /// `{number}`: the receipt number of the voided sale.
  static const String typeVoidOfSale = 'Anulación · Venta N° {number}';
  static const String typeWithdrawal = 'Retiro';
  static const String typeDeposit = 'Ingreso';
  static const String typeTabPayment = 'Cobro de fiado';

  /// `{name}`: the customer.
  static const String typeTabPaymentOf = 'Cobro de fiado · {name}';
  static const String typeVoidOfTabPayment =
      'Anulación · Cobro de fiado de {name}';
  static const String typeReturnableRefund = 'Devolución de envase';
  static const String typeExternalWithdrawal = 'Salida externa';

  // --------------------------------------------------------------- Errors
  static const String validationAmountInvalid =
      'Escribe un monto válido, por ejemplo 12.50 o 1,526.50.';
  static const String validationAmountPositive =
      'El monto tiene que ser mayor que cero.';
  static const String validationReasonRequired =
      'Escribe el motivo del retiro o del ingreso.';
  static const String signInRequired =
      'Nadie ha iniciado sesión. Vuelve a entrar con tu PIN.';
  static const String sessionAlreadyOpen = 'Ya hay una caja abierta.';
  static const String noOpenSession = 'No hay una caja abierta.';
  static const String loadFailed = 'No se pudo leer la caja.';
}
