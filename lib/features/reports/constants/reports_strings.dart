import 'package:licoreria_system/core/constants/app_strings.dart';

/// The texts of "Reportes". Spanish, as the shopkeeper reads them.
abstract final class ReportsStrings {
  static const String title = 'Reportes';

  static const String day = 'Día';
  static const String week = 'Semana';
  static const String month = 'Mes';
  static const String previous = 'Anterior';
  static const String next = 'Siguiente';

  /// `{first}`, `{last}`.
  static const String weekLabel = 'Del {first} al {last}';

  /// `{month}`, `{year}`.
  static const String monthLabel = '{month} {year}';

  static const String summarySection = 'Resumen';
  static const String productsSection = 'Productos';
  static const String paymentsSection = 'Pagos y horas';
  static const String exitsSection = 'Anuladas y salidas';

  static const String sold = 'Vendido';
  static const String salesCount = 'Ventas';
  static const String grossProfit = 'Ganancia bruta';
  static const String margin = 'Margen';
  static const String chilledRevenue = 'Por frío';
  static const String deposits = 'Depósitos cobrados';

  /// `{percent}`.
  static const String percent = '{percent}%';
  static const String noFigure = '—';

  /// `{amount}`.
  static const String soldWithoutCost =
      '{amount} vendidos sin costo conocido no entran en la ganancia.';

  static const String byDayTitle = 'Por día';
  static const String bestSellersTitle = 'Más vendidos';
  static const String nonMovingTitle = 'Sin movimiento en 30 días';
  static const String byMethodTitle = 'Por método de pago';
  static const String byHourTitle = 'Por hora';
  static const String voidedTitle = 'Ventas anuladas';
  static const String exitsTitle = 'Salidas sin venta';

  static const String columnDay = 'Día';
  static const String columnSales = 'Ventas';
  static const String columnSold = 'Vendido';
  static const String columnProfit = 'Ganancia';
  static const String columnProduct = 'Producto';
  static const String columnUnits = 'Unidades';
  static const String columnStock = 'Stock';
  static const String columnLastSale = 'Última venta';
  static const String columnMethod = 'Método';
  static const String columnAmount = 'Monto';
  static const String columnHour = 'Hora';
  static const String columnNumber = 'N.º';
  static const String columnDate = 'Fecha';
  static const String columnTotal = 'Total';
  static const String columnReason = 'Motivo';
  static const String columnVoidedBy = 'Anuló';
  static const String columnType = 'Tipo';
  static const String columnCost = 'Costo';

  static const String neverSold = 'Nunca se vendió';
  static const String noCost = 'Sin costo';

  /// `{hour}`, with two digits.
  static const String hour = '{hour}:00';

  /// The last row of the payments by method.
  static const String paymentsTotal = 'Total';
  static const String paymentsNote = 'Incluye los depósitos cobrados.';

  static const String shrinkageCost = 'Costo de mermas';
  static const String ownUseCost = 'Costo de autoconsumo';
  static const String externalWithdrawalCost = 'Costo de salidas externas';
  static const String cashReceived = 'Cobrado en efectivo';

  static const String noSales = 'No hay ventas en este periodo.';
  static const String noNonMoving = 'No hay productos sin movimiento.';
  static const String noVoided = 'No hay ventas anuladas en este periodo.';
  static const String noExits = 'No hay salidas en este periodo.';

  // --------------------------------------------------------------- CSV files

  static const String export = 'Exportar CSV';

  /// `{folder}` is the full path.
  static const String exported = 'Se guardó en {folder}.';
  static const String openFolder = 'Abrir carpeta';

  /// `{file}`: there are nine, and she has to know which one to close.
  static const String exportFailed =
      'No se pudo guardar {file}. Ciérralo si está abierto y vuelve a '
      'intentarlo.';

  static const String columnSoldWithoutCost = 'Vendido sin costo';

  /// `{table}`, and the `{first}` and `{last}` day of the period.
  static const String fileName = '{table}_{first}_{last}.csv';

  /// `{today}`: this table is of the last 30 days, not of the period.
  static const String fileNonMoving = 'sin-movimiento_{today}.csv';

  static const String fileSummary = 'resumen';
  static const String fileByDay = 'por-dia';
  static const String fileProducts = 'productos';
  static const String filePayments = 'pagos';
  static const String fileHours = 'horas';
  static const String fileVoided = 'anuladas';
  static const String fileExits = 'salidas';
  static const String fileExitTotals = 'salidas-totales';

  /// "17:00", for the hour 17.
  static String hourLabel(int hourOfDay) =>
      AppStrings.replace(hour, {'hour': '$hourOfDay'.padLeft(2, '0')});
}
