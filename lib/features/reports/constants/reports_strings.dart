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

  static const String columnDay = 'Día';
  static const String columnSales = 'Ventas';
  static const String columnSold = 'Vendido';
  static const String columnProfit = 'Ganancia';
  static const String columnProduct = 'Producto';
  static const String columnUnits = 'Unidades';
  static const String columnStock = 'Stock';
  static const String columnLastSale = 'Última venta';

  static const String neverSold = 'Nunca se vendió';

  static const String noSales = 'No hay ventas en este periodo.';
  static const String noNonMoving = 'No hay productos sin movimiento.';
}
