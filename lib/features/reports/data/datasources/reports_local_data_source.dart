import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/database/store_cutoff.dart';
import 'package:licoreria_system/core/datasources/base_local_data_source.dart';
import 'package:licoreria_system/core/inventory/stock_exit_type.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/core/utils/business_day.dart';
import 'package:licoreria_system/core/utils/clock.dart';
import 'package:licoreria_system/core/utils/search_text.dart';
import 'package:licoreria_system/features/reports/domain/entities/best_seller.dart';
import 'package:licoreria_system/features/reports/domain/entities/non_moving_product.dart';
import 'package:licoreria_system/features/reports/domain/entities/payment_total.dart';
import 'package:licoreria_system/features/reports/domain/entities/period_report.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_day.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_figures.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_hour.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_period.dart';
import 'package:licoreria_system/features/reports/domain/entities/stock_exit.dart';
import 'package:licoreria_system/features/reports/domain/entities/stock_exit_totals.dart';
import 'package:licoreria_system/features/reports/domain/entities/voided_sale.dart';
import 'package:licoreria_system/features/reports/domain/usecases/gross_profit_rules.dart';

/// Reads what the reports show (BR-101). It writes nothing.
///
/// **What was sold is read from the snapshots of `sale_lines`**, never through
/// `products` or `packagings` (BR-100, prohibition 9). `products` is read for
/// what sits on the shelf today, the products with no recent sale, and for one
/// thing of the past: **the name of what left without a sale**, and nothing
/// else, because `stock_movements` keeps none.
@lazySingleton
class ReportsLocalDataSource extends BaseLocalDataSource {
  const ReportsLocalDataSource(super.database, this._clock);

  final Clock _clock;

  /// Re-read on any write to the tables it reads; the repository deduplicates
  /// what comes out (ADR-0033).
  Stream<PeriodReport> watchReport(ReportPeriod period, DateTime today) =>
      database
          .watchTables({
            database.salesTable,
            database.saleLinesTable,
            database.salePaymentsTable,
            database.stockMovementsTable,
            database.cashMovementsTable,
            database.productsTable,
            database.usersTable,
            database.storeTable,
          })
          .asyncMap(
            (_) => database.transaction(() => _readReport(period, today)),
          );

  Future<DateTime> businessToday() => guard(
    () async => BusinessDay.of(
      _clock.now().millisecondsSinceEpoch,
      cutoffMinutes: await database.readCutoffMinutes(),
    ),
    context: 'businessToday',
  );

  Future<PeriodReport> _readReport(ReportPeriod period, DateTime today) async {
    final cutoff = await database.readCutoffMinutes();
    final bounds = period.bounds(cutoff);
    final lines = await _readSoldLines(bounds);

    final total = ProfitTally();
    final sales = <String>{};
    var sold = 0;
    var chilled = 0;
    var deposits = 0;
    final days = {for (final day in period.daysUpTo(today)) day: _Sum()};
    final hours = <int, _Sum>{};
    final products = <String, _Sum>{};

    for (final line in lines) {
      sales.add(line.saleId);
      final hour = hours[_hourOf(line.occurredAt)] ??= _Sum();
      hour.sales.add(line.saleId);
      if (line.isDeposit) {
        deposits += line.subtotal;
        continue;
      }
      hour.add(line);
      sold += line.subtotal;
      if (line.isChilled) {
        chilled += line.chilledSurcharge * line.packagingQuantity;
      }
      total.add(
        subtotal: line.subtotal,
        unitCost: line.baseUnitCost,
        units: line.baseQuantity,
      );
      final day = BusinessDay.of(line.occurredAt, cutoffMinutes: cutoff);
      days[day]?.add(line);
      // The lines come oldest first, so the last name is the latest.
      (products[line.productId] ??= _Sum())
        ..name = line.productName
        ..add(line);
    }

    final stockExits = await _readStockExits(bounds);
    return PeriodReport(
      figures: ReportFigures(
        sold: sold,
        salesCount: sales.length,
        grossProfit: total.grossProfit,
        marginPercent: total.marginPercent,
        soldWithoutCost: total.soldWithoutCost,
        chilledRevenue: chilled,
        depositsCollected: deposits,
      ),
      days: [
        for (final MapEntry(key: day, value: sum) in days.entries)
          ReportDay(
            day: day,
            salesCount: sum.sales.length,
            sold: sum.sold,
            grossProfit: sum.profit.grossProfit,
          ),
      ],
      bestSellers: _ranked(products),
      nonMoving: await _readNonMoving(today, cutoff),
      payments: await _readPayments(bounds),
      hours: _fromCutoff(hours, cutoff),
      voidedSales: await _readVoidedSales(bounds),
      stockExits: stockExits,
      exitTotals: StockExitTotals(
        shrinkageCost: _costOf(StockExitType.shrinkage, stockExits),
        ownUseCost: _costOf(StockExitType.ownUse, stockExits),
        externalWithdrawalCost: _costOf(
          StockExitType.externalWithdrawal,
          stockExits,
        ),
        cashReceived: await _readCashOfExits(bounds),
      ),
    );
  }

  /// The hour of the clock at the store.
  static int _hourOf(int epochMs) =>
      DateTime.fromMillisecondsSinceEpoch(epochMs).hour;

  /// In the order of the business day: with the cutoff at 05:00, midnight comes
  /// after 23:00.
  static List<ReportHour> _fromCutoff(Map<int, _Sum> hours, int cutoff) {
    final cutoffHour = cutoff ~/ Duration.minutesPerHour;
    int placeOf(int hour) => (hour - cutoffHour) % Duration.hoursPerDay;
    final ordered = hours.keys.toList()
      ..sort((a, b) => placeOf(a).compareTo(placeOf(b)));
    return [
      for (final hour in ordered)
        ReportHour(
          hour: hour,
          salesCount: hours[hour]!.sales.length,
          sold: hours[hour]!.sold,
        ),
    ];
  }

  /// What the completed sales between the bounds were paid with (BR-22). What
  /// was paid back of a tab is not in `sale_payments` (BR-81).
  Future<List<PaymentTotal>> _readPayments(
    ({int start, int end}) bounds,
  ) async {
    final rows = await database
        .customSelect(
          '''
          SELECT p.method, SUM(p.amount) AS amount
          FROM sale_payments p
          JOIN sales s ON s.id = p.sale_id
          WHERE s.status = 'completed' AND s.deleted_at IS NULL
            AND p.deleted_at IS NULL
            AND s.occurred_at >= ? AND s.occurred_at < ?
          GROUP BY p.method
          ''',
          variables: [Variable<int>(bounds.start), Variable<int>(bounds.end)],
        )
        .get();
    final amounts = {
      for (final row in rows)
        PaymentMethod.values.byName(row.read<String>('method')): row.read<int>(
          'amount',
        ),
    };
    return [
      for (final method in PaymentMethod.values)
        PaymentTotal(method: method, amount: amounts[method] ?? 0),
    ];
  }

  /// The lines of the completed sales between the bounds (BR-102), oldest
  /// first.
  Future<List<_SoldLine>> _readSoldLines(({int start, int end}) bounds) async {
    final rows = await database
        .customSelect(
          '''
          SELECT s.id AS sale_id, s.occurred_at, l.product_id, l.product_name,
                 l.base_quantity, l.packaging_quantity, l.is_chilled,
                 l.applied_chilled_surcharge, l.subtotal, l.base_unit_cost,
                 l.is_returnable_line
          FROM sales s
          JOIN sale_lines l ON l.sale_id = s.id
          WHERE s.status = 'completed' AND s.deleted_at IS NULL
            AND l.deleted_at IS NULL
            AND s.occurred_at >= ? AND s.occurred_at < ?
          ORDER BY s.occurred_at, s.receipt_number, l.rowid
          ''',
          variables: [Variable<int>(bounds.start), Variable<int>(bounds.end)],
        )
        .get();
    return [
      for (final row in rows)
        (
          saleId: row.read<String>('sale_id'),
          occurredAt: row.read<int>('occurred_at'),
          productId: row.read<String>('product_id'),
          productName: row.read<String>('product_name'),
          baseQuantity: row.read<int>('base_quantity'),
          packagingQuantity: row.read<int>('packaging_quantity'),
          isChilled: row.read<bool>('is_chilled'),
          chilledSurcharge: row.read<int>('applied_chilled_surcharge'),
          subtotal: row.read<int>('subtotal'),
          baseUnitCost: row.read<int>('base_unit_cost'),
          isDeposit: row.read<bool>('is_returnable_line'),
        ),
    ];
  }

  /// The voided sales made between the bounds, whenever they were voided
  /// (BR-102), newest first.
  Future<List<VoidedSale>> _readVoidedSales(
    ({int start, int end}) bounds,
  ) async {
    final rows = await database
        .customSelect(
          '''
          SELECT s.id, s.receipt_number, s.occurred_at, s.total, s.void_reason,
                 v.name AS voided_by_name
          FROM sales s
          JOIN users v ON v.id = s.voided_by_user_id
          WHERE s.status = 'voided' AND s.deleted_at IS NULL
            AND s.occurred_at >= ? AND s.occurred_at < ?
          ORDER BY s.occurred_at DESC, s.receipt_number DESC
          ''',
          variables: [Variable<int>(bounds.start), Variable<int>(bounds.end)],
        )
        .get();
    return [
      for (final row in rows)
        VoidedSale(
          id: row.read<String>('id'),
          receiptNumber: row.read<int>('receipt_number'),
          occurredAt: DateTime.fromMillisecondsSinceEpoch(
            row.read<int>('occurred_at'),
          ),
          total: row.read<int>('total'),
          reason: row.read<String>('void_reason'),
          voidedByName: row.read<String>('voided_by_name'),
        ),
    ];
  }

  /// What left without a sale between the bounds (BR-104), newest first. A
  /// stocktake's adjustment is not one.
  Future<List<StockExit>> _readStockExits(({int start, int end}) bounds) async {
    final types = {for (final type in StockExitType.values) type.stored: type};
    final rows = await database
        .customSelect(
          '''
          SELECT m.id, m.occurred_at, m.type, p.name AS product_name,
                 m.base_quantity, m.base_unit_cost, m.reason
          FROM stock_movements m
          JOIN products p ON p.id = m.product_id
          WHERE m.type IN (${types.keys.map((_) => '?').join(', ')})
            AND m.deleted_at IS NULL
            AND m.occurred_at >= ? AND m.occurred_at < ?
          ORDER BY m.occurred_at DESC, m.rowid DESC
          ''',
          variables: [
            for (final type in types.keys) Variable<String>(type),
            Variable<int>(bounds.start),
            Variable<int>(bounds.end),
          ],
        )
        .get();
    return [for (final row in rows) _stockExit(row, types)];
  }

  static StockExit _stockExit(QueryRow row, Map<String, StockExitType> types) {
    final units = -row.read<int>('base_quantity');
    // 0 is a cost not known yet (BR-61).
    final unitCost = row.read<int?>('base_unit_cost') ?? 0;
    return StockExit(
      id: row.read<String>('id'),
      occurredAt: DateTime.fromMillisecondsSinceEpoch(
        row.read<int>('occurred_at'),
      ),
      type: types[row.read<String>('type')]!,
      productName: row.read<String>('product_name'),
      units: units,
      cost: unitCost == 0 ? null : units * unitCost,
      reason: row.read<String>('reason'),
    );
  }

  static int _costOf(StockExitType type, List<StockExit> exits) => exits
      .where((exit) => exit.type == type)
      .fold(0, (total, exit) => total + (exit.cost ?? 0));

  /// The cash that external withdrawals brought in between the bounds (BR-63).
  Future<int> _readCashOfExits(({int start, int end}) bounds) async {
    final row = await database
        .customSelect(
          '''
          SELECT COALESCE(SUM(amount), 0) AS received
          FROM cash_movements
          WHERE type = 'external_withdrawal' AND deleted_at IS NULL
            AND occurred_at >= ? AND occurred_at < ?
          ''',
          variables: [Variable<int>(bounds.start), Variable<int>(bounds.end)],
        )
        .getSingle();
    return row.read<int>('received');
  }

  /// Most units first, then by name.
  static List<BestSeller> _ranked(Map<String, _Sum> products) {
    final byName = SearchText.alphabetical([
      for (final MapEntry(key: id, value: sum) in products.entries)
        BestSeller(
          productId: id,
          name: sum.name,
          units: sum.units,
          sold: sum.sold,
          grossProfit: sum.profit.grossProfit,
        ),
    ], textOf: (row) => row.name);
    return _mostFirst(byName, (row) => row.units);
  }

  Future<List<NonMovingProduct>> _readNonMoving(
    DateTime today,
    int cutoff,
  ) async {
    final recent = ReportPeriod.recentStart(today, cutoff);
    final rows = await database.customSelect('''
      SELECT p.id, p.name, p.current_stock, last.occurred_at
      FROM products p
      LEFT JOIN (
        SELECT l.product_id, MAX(s.occurred_at) AS occurred_at
        FROM sale_lines l
        JOIN sales s ON s.id = l.sale_id
        WHERE s.status = 'completed' AND s.deleted_at IS NULL
          AND l.deleted_at IS NULL AND l.is_returnable_line = 0
        GROUP BY l.product_id
      ) last ON last.product_id = p.id
      WHERE p.is_active = 1 AND p.deleted_at IS NULL AND p.is_returnable = 0
    ''').get();
    final products = [
      for (final row in rows)
        if ((row.read<int?>('occurred_at') ?? 0) < recent)
          NonMovingProduct(
            productId: row.read<String>('id'),
            name: row.read<String>('name'),
            stock: row.read<int>('current_stock'),
            lastSaleDay: switch (row.read<int?>('occurred_at')) {
              null => null,
              final at => BusinessDay.of(at, cutoffMinutes: cutoff),
            },
          ),
    ];
    return _mostFirst(
      SearchText.alphabetical(products, textOf: (row) => row.name),
      (row) => row.stock,
    );
  }

  /// [items] with the largest [figureOf] first, those with the same figure
  /// kept in the order given: `List.sort` alone would not.
  static List<T> _mostFirst<T>(List<T> items, int Function(T) figureOf) {
    final indexed = [...items.indexed]
      ..sort((a, b) {
        final byFigure = figureOf(b.$2).compareTo(figureOf(a.$2));
        return byFigure != 0 ? byFigure : a.$1.compareTo(b.$1);
      });
    return [for (final (_, item) in indexed) item];
  }
}

/// One merchandise or deposit line of a completed sale.
typedef _SoldLine = ({
  String saleId,
  int occurredAt,
  String productId,
  String productName,
  int baseQuantity,
  int packagingQuantity,
  bool isChilled,
  int chilledSurcharge,
  int subtotal,
  int baseUnitCost,
  bool isDeposit,
});

/// What the merchandise lines of a day, an hour or a product add up to.
class _Sum {
  final Set<String> sales = {};
  final ProfitTally profit = ProfitTally();
  String name = '';
  int units = 0;
  int sold = 0;

  void add(_SoldLine line) {
    sales.add(line.saleId);
    units += line.baseQuantity;
    sold += line.subtotal;
    profit.add(
      subtotal: line.subtotal,
      unitCost: line.baseUnitCost,
      units: line.baseQuantity,
    );
  }
}
