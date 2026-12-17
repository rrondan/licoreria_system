/// Every user-facing text of the printing feature — prohibition 7. Spanish, as
/// the shopkeeper reads it; `{name}` placeholders go through
/// `AppStrings.replace`.
///
/// The receipt's own text is here too, and it is **ASCII on purpose**: the
/// printer's code page is not yet known (open question 1), and the template in
/// `docs/hardware/escpos-printer.md` is written without accents so it prints
/// the same on any of them.
abstract final class PrintingStrings {
  // ------------------------------------------------------------ Shell status
  /// The dark bar, when one ticket did not print. BR-91.
  static const String barOneUnprinted = '1 ticket sin imprimir';

  /// `{count}`: two or more.
  static const String barManyUnprinted = '{count} tickets sin imprimir';
  static const String retry = 'Reintentar';

  // ------------------------------------------------------------ Queue dialog
  static const String queueTitle = 'Tickets sin imprimir';
  static const String queueHelp =
      'La venta ya quedó registrada. Estos tickets esperan a la impresora; '
      'revisa el papel y el cable y pulsa Reintentar.';
  static const String queueEmpty = 'Todos los tickets se imprimieron.';
  static const String retryAll = 'Reintentar todos';
  static const String discard = 'Descartar';
  static const String close = 'Cerrar';

  /// `{number}`: the receipt number, six digits.
  static const String jobSaleReceipt = 'Ticket {number}';

  /// `{number}`.
  static const String jobReprint = 'Reimpresión del ticket {number}';
  static const String jobSessionClose = 'Cierre de caja';
  static const String jobPending = 'En cola';

  /// `{attempt}`, `{max}`.
  static const String jobRetrying = 'Reintentando ({attempt} de {max})';
  static const String jobFailed = 'No se imprimió';

  // ------------------------------------------------------------ Printer page
  static const String printerTitle = 'Impresora';
  static const String printerHelp =
      'Elige la impresora de tickets. Los tickets se envían a la que esté en '
      'uso; si no hay ninguna, esperan en la cola sin frenar la venta.';
  static const String loadingPrinters = 'Buscando impresoras…';
  static const String installedPrinters = 'Impresoras de Windows';
  static const String noInstalledPrinters =
      'Windows no tiene ninguna impresora instalada. Conéctala, instala su '
      'driver y pulsa Actualizar.';
  static const String noPrinterSelected =
      'Ninguna impresora en uso: los tickets esperan en la cola.';
  static const String inUse = 'En uso';
  static const String useThis = 'Usar esta';
  static const String refresh = 'Actualizar';
  static const String printTest = 'Imprimir prueba';
  static const String printingTest = 'Imprimiendo…';

  /// `{name}`.
  static const String testSent = 'Prueba enviada a {name}.';

  /// The fake printer of ADR-0028, offered off Windows and in the demo.
  static const String filePrinterName = 'Archivo (sin impresora)';

  // --------------------------------------------------------------- Failures
  static const String saleNotFound = 'No se encontró la venta del ticket.';

  /// `{number}`.
  static const String saleVoided =
      'La venta N° {number} está anulada: su ticket no se imprime.';
  static const String closeNotFound = 'Todavía no hay ningún cierre de caja.';
  static const String printersNotListed =
      'Windows no pudo listar las impresoras.';
  static const String printerNotFound =
      'No se encontró la impresora elegida. Revisa que esté instalada.';
  static const String printerNotSelected =
      'No hay impresora elegida. El admin la elige en Impresora.';
  static const String printerRefused = 'La impresora no aceptó el ticket.';
  static const String paperOut = 'La impresora no tiene papel.';
  static const String coverOpen = 'La tapa de la impresora está abierta.';
  static const String printerOffline =
      'La impresora está apagada o desconectada.';
  static const String printerPaused =
      'La impresora está en pausa en Windows. Reanúdala.';
  static const String printerError = 'La impresora reporta un error.';
  static const String fileNotWritten = 'No se pudo guardar el ticket.';
  static const String settingsNotRead =
      'No se pudo leer cuál es la impresora en uso.';
  static const String settingsNotSaved =
      'No se pudo guardar la impresora elegida.';
  static const String queueNotRead = 'No se pudo leer la cola de impresión.';
  static const String queueNotUpdated =
      'No se pudo actualizar la cola de impresión.';

  /// What the spooler calls the job, in Windows' own queue.
  static const String spoolDocumentName = 'Ticket';

  // ----------------------------------------------- Receipt (ASCII, printed)
  static const String receiptRuc = 'RUC: ';
  static const String receiptPhone = 'Tel: ';
  static const String receiptNumber = 'TICKET INTERNO Nro. ';
  static const String receiptReprint = '*** REIMPRESION ***';
  static const String receiptBusinessDay = 'Dia operativo: ';
  static const String receiptQuantity = 'CANT';
  static const String receiptDescription = 'DESCRIPCION';
  static const String receiptAmount = 'IMPORTE';
  static const String receiptChilled = 'HELADA';
  static const String receiptDeposits = 'DEPOSITOS';
  static const String receiptSubtotal = 'SUBTOTAL';
  static const String receiptDiscount = 'DESCUENTO';
  static const String receiptTotal = 'TOTAL';
  static const String receiptCurrency = 'S/';
  static const String receiptChange = 'Vuelto';
  static const String receiptBoleta = 'Boleta: ';
  static const String receiptCustomer = 'Cliente: ';

  /// BR-40 — mandatory, never shrunk.
  static const String receiptNotice =
      'ESTE DOCUMENTO NO ES COMPROBANTE DE PAGO';
  static const String receiptNoticeHelp = 'Solicite su boleta si la requiere';

  static const String receiptCash = 'Efectivo';
  static const String receiptYape = 'Yape';
  static const String receiptPlin = 'Plin';
  static const String receiptCard = 'Tarjeta';
  static const String receiptTab = 'Fiado';

  // --------------------------------------- Closing summary (ASCII, printed)
  static const String closeTitle = 'CIERRE DE CAJA';
  static const String closeOpened = 'Abierta ';
  static const String closeClosed = 'Cerrada ';
  static const String closeSales = 'Ventas: ';
  static const String closeVoidedSales = 'Anuladas: ';
  static const String closeSold = 'Vendido';
  static const String closeDeposits = 'Depositos de envases';
  static const String closeDiscounts = 'Descuentos';
  static const String closeTotalSold = 'TOTAL VENDIDO';

  /// What customers paid of their tabs, by whatever method.
  static const String closeTabPayments = 'COBROS DE FIADO';
  static const String closeOpeningFloat = 'Monto inicial';
  static const String closeCashSales = 'Ventas en efectivo';
  static const String closeCashTabPayments = 'Fiado cobrado en efectivo';
  static const String closeVoids = 'Anulaciones';
  static const String closeCashDeposits = 'Ingresos';
  static const String closeExternalWithdrawals = 'Salidas externas';
  static const String closeWithdrawals = 'Retiros';
  static const String closeRefunds = 'Devolucion de envases';
  static const String closeOthers = 'Otros movimientos';
  static const String closeExpected = 'ESPERADO';
  static const String closeCounted = 'CONTADO';
  static const String closeShort = 'FALTAN';
  static const String closeOver = 'SOBRAN';
  static const String closeBalanced = 'CUADRA';
  static const String closeNotes = 'Nota: ';

  /// BR-43. `{amount}`: the threshold. `{count}`.
  static const String closeUndocumentedSmall =
      'Sin boleta hasta S/ {amount} ({count})';
  static const String closeUndocumentedLarge =
      'Sin boleta, mas de S/ {amount} ({count})';
  static const String closeConsolidated = '  Boleta unica';
  static const String closeNotIssued = 'SIN ANOTAR';

  static const String testTitle = 'PRUEBA DE IMPRESION';
  static const String testBody = 'Si se lee esto, la impresora funciona.';

  /// `{columns}`.
  static const String testColumns = 'Ancho: {columns} columnas';
}
