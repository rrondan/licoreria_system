/// Every user-facing text of the customers feature — prohibition 7. Spanish,
/// as the shopkeeper reads it; `{name}` placeholders go through
/// `AppStrings.replace`.
abstract final class CustomersStrings {
  // ------------------------------------------------------------------- List
  static const String title = 'Clientes';
  static const String oneCustomer = '1 cliente';

  /// `{count}`.
  static const String manyCustomers = '{count} clientes';

  /// `{amount}`: what every tab adds up to, without those in their favour.
  static const String totalOwed = 'deben {amount} en total';
  static const String searchLabel = 'Buscar por nombre';
  static const String create = 'Nuevo cliente';
  static const String noCustomers =
      'Todavía no hay clientes. Registra a quien le fías.';
  static const String noCustomersAssistant =
      'Todavía no hay clientes. El administrador los registra.';

  /// `{query}`.
  static const String noMatches = 'Ningún cliente coincide con «{query}».';
  static const String chipNoTab = 'Sin fiado';
  static const String chipOverLimit = 'Pasó su límite';
  static const String loadFailed = 'No se pudieron leer los clientes.';

  // ----------------------------------------------------------------- Detail
  static const String pickCustomer = 'Elige un cliente para ver su cuenta.';
  static const String owes = 'Debe';
  static const String owesNothing = 'No debe nada';
  static const String inFavour = 'A su favor';

  /// `{limit}`.
  static const String limit = 'Límite {limit}';
  static const String noLimit = 'Sin límite';

  /// BR-82. `{limit}`.
  static const String overLimit = 'Pasó su límite de {limit}';

  /// BR-80: not allowed a tab, with nothing owed, owing, or with money in
  /// their favour.
  static const String tabNotAllowed = 'No tiene fiado permitido.';
  static const String tabNotAllowedOwing =
      'No tiene fiado permitido: puede pagar lo que debe, pero no llevar más.';
  static const String tabNotAllowedInFavour =
      'No tiene fiado permitido: no puede usar lo que tiene a su favor.';

  /// BR-80, for whoever could change it.
  static const String priorDebtNeedsTab =
      'Para anotarle una deuda anterior, permite el fiado en «Editar».';
  static const String recordPayment = 'Cobrar fiado';
  static const String edit = 'Editar';
  static const String recordPriorDebt = 'Anotar deuda anterior';
  static const String history = 'Movimientos';
  static const String noHistory = 'Todavía no tiene movimientos.';

  /// `{number}`.
  static const String movementSale = 'Venta N° {number}';
  static const String movementPriorDebt = 'Deuda anterior';

  /// `{method}`.
  static const String movementPayment = 'Pago · {method}';

  /// `{name}`, `{reason}`.
  static const String voidedBy = 'Anulado por {name}: {reason}';
  static const String voidAction = 'Anular';

  // --------------------------------------------------------- Customer dialog
  static const String createTitle = 'Nuevo cliente';
  static const String editTitle = 'Editar cliente';
  static const String nameLabel = 'Nombre';
  static const String phoneLabel = 'Teléfono (opcional)';
  static const String notesLabel = 'Nota (opcional)';
  static const String notesHint = 'Por ejemplo: vecino del segundo piso';
  static const String tabEnabledLabel = 'Puede llevar fiado';
  static const String limitLabel = 'Límite de fiado (S/, opcional)';

  /// BR-82, following the field. `{limit}`.
  static const String limitNote =
      'Si debe más de {limit}, el sistema avisa pero deja fiar.';
  static const String noLimitNote =
      'Sin límite: puede deber cualquier monto y el sistema no avisa.';
  static const String save = 'Guardar';
  static const String saving = 'Guardando…';
  static const String cancel = 'Cancelar';

  /// `{name}`.
  static const String saved = 'Datos de {name} guardados.';

  // ---------------------------------------------------------- Payment dialog

  /// `{name}`.
  static const String paymentTitle = 'Cobrar fiado a {name}';

  /// `{amount}`.
  static const String paymentOwes = 'Debe {amount}.';
  static const String amountLabel = 'Monto (S/)';

  /// `{amount}`.
  static const String payAll = 'Todo: {amount}';
  static const String methodLabel = '¿Cómo paga?';
  static const String paymentConfirm = 'Registrar pago';

  /// `{amount}`, `{name}`.
  static const String paymentRecorded =
      'Pago de {amount} de {name} registrado.';

  // ------------------------------------------------------- Prior debt dialog

  /// `{name}`.
  static const String priorDebtTitle = 'Deuda anterior de {name}';
  static const String priorDebtHelp =
      'Lo que ya debía antes de usar el sistema, por ejemplo en el cuaderno. '
      'No mueve la caja ni el stock.';
  static const String priorDebtNoteLabel = 'De dónde viene';
  static const String priorDebtNoteHint = 'Por ejemplo: cuaderno, noviembre';

  /// `{amount}`, `{name}`.
  static const String priorDebtRecorded =
      'Deuda anterior de {amount} anotada a {name}.';

  // ------------------------------------------------------------- Void dialog
  static const String voidPaymentTitle = 'Anular pago';
  static const String voidPriorDebtTitle = 'Anular deuda anterior';

  static const String voidPaymentHelp =
      'El pago queda en sus movimientos como anulado, con el motivo.';
  static const String voidPriorDebtHelp =
      'La deuda queda en sus movimientos como anulada, con el motivo.';

  /// What the balance will be. `{name}`, `{amount}`.
  static const String willOwe = '{name} pasa a deber {amount}.';
  static const String willOweNothing = '{name} queda sin deuda.';
  static const String willBeInFavour = '{name} queda con {amount} a su favor.';

  /// `{amount}`: from the drawer. Both texts leave room for a payment recorded
  /// wrong (customer, amount or method), where nothing is given back.
  static const String voidPaymentCash =
      'Si el cliente quiere su dinero, devuélvele {amount} de la caja. Si '
      'solo lo registraste mal (cliente, monto o forma de pago), no devuelvas '
      'nada y registra el pago correcto.';

  /// `{amount}`, `{method}`.
  static const String voidPaymentOther =
      'Si el cliente quiere su dinero, devuélvele {amount} por {method}, fuera '
      'del sistema. Si solo lo registraste mal (cliente, monto o forma de '
      'pago), no devuelvas nada y registra el pago correcto.';
  static const String reasonLabel = 'Motivo';
  static const String reasonHint = 'Por ejemplo: me equivoqué de cliente';
  static const String voidAnyway = 'Anular igual';

  /// As BR-77. There is a difference only if the money is given back.
  /// `{expected}`.
  static const String voidOverdraw =
      'Según el sistema hay {expected} en caja, menos que este pago. Si '
      'devuelves el dinero, la diferencia saldrá en el arqueo. ¿Anular igual?';
  static const String voided = 'Movimiento anulado.';

  // ------------------------------------------------------------- Validation
  static const String signInRequired =
      'Nadie ha iniciado sesión. Vuelve a entrar con tu PIN.';
  static const String nameRequired = 'Escribe el nombre del cliente.';
  static const String amountInvalid =
      'Escribe un monto válido, por ejemplo 12.50 o 1,526.50.';
  static const String amountPositive = 'El monto tiene que ser mayor que cero.';
  static const String noteRequired = 'Escribe de dónde viene la deuda.';
  static const String reasonRequired = 'Escribe por qué se anula.';
  static const String methodInvalid = 'Elige cómo paga.';

  // ------------------------------------------------------------- Datasource
  static const String customerNotFound = 'No se encontró ese cliente.';

  /// BR-83. `{balance}`.
  static const String paymentTooLarge =
      'Solo debe {balance}: no se puede cobrar más.';

  /// BR-20.
  static const String noOpenSession =
      'No hay caja abierta. Ábrela para cobrar el fiado.';

  /// BR-76.
  static const String earlierDaySession =
      'La caja abierta es de un día anterior. Ciérrala y abre la de hoy para '
      'cobrar el fiado.';
  static const String movementNotFound = 'No se encontró ese movimiento.';
  static const String alreadyVoided = 'Ese movimiento ya está anulado.';

  /// BR-24: the sale takes it back.
  static const String voidTheSale =
      'Ese cargo es de una venta: se quita anulando la venta en Ventas.';
  static const String voidPaymentOnlyOpenSession =
      'Solo se anula un pago de la caja abierta.';
  static const String voidPaymentEarlierDay =
      'Este pago es de un día anterior y ya no se puede anular.';
  static const String cannotVoidOthers =
      'Solo puedes anular los pagos que tú cobraste. Pídeselo al '
      'administrador.';
}
