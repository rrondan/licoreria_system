import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/datasources/boleta_local_data_source.dart';
import 'package:licoreria_system/core/datasources/cash_session_local_data_source.dart';
import 'package:licoreria_system/core/datasources/inventory_local_data_source.dart';
import 'package:licoreria_system/core/datasources/tab_local_data_source.dart';
import 'package:licoreria_system/core/inventory/stock_exit_type.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/features/catalog/data/datasources/catalog_local_data_source.dart';
import 'package:licoreria_system/features/reports/domain/entities/best_seller.dart';
import 'package:licoreria_system/features/reports/domain/entities/non_moving_product.dart';
import 'package:licoreria_system/features/reports/domain/entities/payment_total.dart';
import 'package:licoreria_system/features/reports/domain/entities/period_report.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_day.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_figures.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_hour.dart';
import 'package:licoreria_system/features/reports/domain/entities/stock_exit.dart';
import 'package:licoreria_system/features/reports/domain/entities/stock_exit_totals.dart';
import 'package:licoreria_system/features/reports/domain/entities/voided_sale.dart';
import 'package:licoreria_system/features/sales/data/datasources/sales_local_data_source.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart.dart';
import 'package:licoreria_system/features/sales/domain/entities/recorded_sale.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';
import 'package:licoreria_system/features/sales/domain/entities/sellable_packaging.dart';

import 'fake_clock.dart';
import 'sales_fixtures.dart';

/// The sales catalog with the app's own write path, for tests that read what
/// was sold: each sale is recorded at the moment given, in a session opened
/// then, as the app would have it.
class ReportTill {
  ReportTill(this.database, this.clock) {
    final outbox = OutboxWriter(database, clock);
    inventory = InventoryLocalDataSource(database, clock, outbox);
    sessions = CashSessionLocalDataSource(database, clock, outbox);
    tab = TabLocalDataSource(database, clock, outbox);
    sales = SalesLocalDataSource(
      database,
      clock,
      outbox,
      inventory,
      sessions,
      BoletaLocalDataSource(database),
      tab,
    );
    catalog = CatalogLocalDataSource(
      database,
      clock,
      outbox,
      inventory,
      sessions,
    );
  }

  final AppDatabase database;
  final FakeClock clock;
  late final InventoryLocalDataSource inventory;
  late final CashSessionLocalDataSource sessions;
  late final TabLocalDataSource tab;
  late final SalesLocalDataSource sales;
  late final CatalogLocalDataSource catalog;

  int _sessionCount = 0;

  /// Closes the open session, if any, and opens one at [at]. The clock is left
  /// there.
  Future<void> openSessionAt(DateTime at) async {
    clock.current = at;
    final ms = at.millisecondsSinceEpoch;
    await database.customStatement(
      "UPDATE cash_sessions SET status = 'closed', closed_at = $ms, "
      'expected_amount = 0, counted_amount = 0, variance = 0, '
      "closed_by_user_id = 'user-admin' WHERE status = 'open'",
    );
    _sessionCount++;
    await database.customStatement(
      'INSERT INTO cash_sessions (id, created_at, updated_at, opened_at, '
      "opening_float, status, opened_by_user_id) VALUES ('report-session-"
      "$_sessionCount', $ms, $ms, $ms, 100000, 'open', 'user-admin')",
    );
  }

  /// Records [cart] at [at], paid in cash unless [payments] say otherwise.
  Future<RecordedSale> sellAt(
    DateTime at,
    Cart cart, {
    List<SalePayment>? payments,
    String? customerId,
  }) async {
    await openSessionAt(at);
    return sales.recordSale(
      cart: cart,
      payments:
          payments ??
          [SalePayment(method: PaymentMethod.cash, amount: cart.total)],
      userId: 'user-admin',
      boleta: null,
      customerId: customerId,
    );
  }

  /// Voids [sale] while its session is still the open one.
  Future<void> voidSale(RecordedSale sale, {String userId = 'user-admin'}) =>
      sales.voidSale(
        saleId: sale.id,
        reason: 'Se equivocó',
        userId: userId,
        mayVoidOthers: true,
        allowOverdraw: true,
      );

  /// Takes [units] of a product out without a sale, now, for [amount] in cash
  /// if given.
  Future<void> recordExit(
    StockExitType type,
    String productId,
    int units, {
    int? amount,
  }) => catalog.recordStockExit(
    productId: productId,
    type: type,
    units: units,
    reason: 'Se rompió',
    amount: amount,
    userId: 'user-admin',
  );
}

/// A cart of [quantity] of [packaging], chilled if asked, with [exchanged]
/// empties handed over.
Cart reportCart(
  SellablePackaging packaging,
  int quantity, {
  bool isChilled = false,
  Map<String, int> exchanged = const {},
}) {
  var cart = cartOf([(packaging, quantity)]);
  if (isChilled) cart = cart.toggleChilled(0);
  return cart.setExchanged(0, exchanged);
}

/// The totals of a period with nothing that left without a sale.
const StockExitTotals noExits = StockExitTotals(
  shrinkageCost: 0,
  ownUseCost: 0,
  externalWithdrawalCost: 0,
  cashReceived: 0,
);

/// A report with nothing sold, but for [sold] if given.
PeriodReport buildReport({
  int sold = 0,
  int salesCount = 0,
  int? grossProfit,
  int? marginPercent,
  int soldWithoutCost = 0,
  int chilledRevenue = 0,
  int depositsCollected = 0,
  List<ReportDay> days = const [],
  List<BestSeller> bestSellers = const [],
  List<NonMovingProduct> nonMoving = const [],
  Map<PaymentMethod, int> payments = const {},
  List<ReportHour> hours = const [],
  List<VoidedSale> voidedSales = const [],
  List<StockExit> stockExits = const [],
  StockExitTotals exitTotals = noExits,
}) => PeriodReport(
  figures: ReportFigures(
    sold: sold,
    salesCount: salesCount,
    grossProfit: grossProfit,
    marginPercent: marginPercent,
    soldWithoutCost: soldWithoutCost,
    chilledRevenue: chilledRevenue,
    depositsCollected: depositsCollected,
  ),
  days: days,
  bestSellers: bestSellers,
  nonMoving: nonMoving,
  payments: [
    for (final method in PaymentMethod.values)
      PaymentTotal(method: method, amount: payments[method] ?? 0),
  ],
  hours: hours,
  voidedSales: voidedSales,
  stockExits: stockExits,
  exitTotals: exitTotals,
);
