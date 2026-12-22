import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/inventory/stock_exit_type.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/features/purchases/data/datasources/purchases_local_data_source.dart';
import 'package:licoreria_system/features/purchases/domain/entities/handed_returnable.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_document_type.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_line.dart';
import 'package:licoreria_system/features/reports/data/datasources/reports_local_data_source.dart';
import 'package:licoreria_system/features/reports/domain/entities/best_seller.dart';
import 'package:licoreria_system/features/reports/domain/entities/period_report.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_figures.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_period.dart';
import 'package:licoreria_system/features/reports/domain/entities/stock_exit_totals.dart';
import 'package:licoreria_system/features/reports/domain/entities/voided_sale.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';

import '../../../../support/cash_fixtures.dart';
import '../../../../support/customers_fixtures.dart';
import '../../../../support/fake_clock.dart';
import '../../../../support/reports_fixtures.dart';
import '../../../../support/sales_fixtures.dart';
import '../../../../support/test_database.dart';

/// The reports against a real database, the sales written as the app writes
/// them.
void main() {
  late AppDatabase database;
  late FakeClock clock;
  late ReportTill till;
  late ReportsLocalDataSource dataSource;

  setUp(() async {
    database = openTestDatabase();
    clock = FakeClock();
    till = ReportTill(database, clock);
    dataSource = ReportsLocalDataSource(database, clock);
    await seedSalesCatalog(database);
  });

  tearDown(() => database.close());

  final today = DateTime(2026, 12, 30);

  Future<PeriodReport> read(
    ReportPeriodKind kind,
    DateTime day, {
    DateTime? seenOn,
  }) =>
      dataSource.watchReport(ReportPeriod.of(kind, day), seenOn ?? today).first;

  Future<ReportFigures> december() async =>
      (await read(ReportPeriodKind.month, DateTime(2026, 12))).figures;

  Future<void> sql(String statement) => database.customStatement(statement);

  test('BR-10, BR-11: a sale at 00:30 on the 1st belongs to the month '
      'before', () async {
    await till.sellAt(DateTime(2026, 12, 1, 0, 30), reportCart(rum(), 1));

    final november = await read(ReportPeriodKind.month, DateTime(2026, 11));
    final lastOfNovember = await read(
      ReportPeriodKind.day,
      DateTime(2026, 11, 30),
    );

    expect(november.figures.sold, 3200);
    expect(november.days.last.sold, 3200);
    expect(lastOfNovember.figures.salesCount, 1);
    expect((await december()).sold, 0);
    expect((await december()).salesCount, 0);
  });

  test('should follow the store\'s cutoff, not the default one', () async {
    await sql(
      'INSERT INTO store (id, created_at, updated_at, trade_name, ruc, '
      'address, nrus_category, cutoff_hour) VALUES '
      "('store', 1, 1, 'Licorería Demo', '00000000000', 'Av. Ficticia 123', "
      "'2', 0)",
    );
    await till.sellAt(DateTime(2026, 12, 1, 0, 30), reportCart(rum(), 1));

    expect((await december()).sold, 3200);
  });

  test('BR-102, BR-103: should leave voided sales and deposits out of what '
      'was sold', () async {
    // 450 of beer and a 50 deposit.
    await till.sellAt(
      DateTime(2026, 12, 10, 10),
      reportCart(pilsenBottle(), 1),
    );
    final voided = await till.sellAt(
      DateTime(2026, 12, 10, 11),
      reportCart(rum(), 1),
    );
    await till.voidSale(voided);

    final figures = await december();

    expect(figures.sold, 450);
    expect(figures.salesCount, 1);
    expect(figures.depositsCollected, 50);
  });

  test(
    'BR-81: should count a sale on a tab, and not the payment of it',
    () async {
      await insertTestCustomer(database);
      await till.sellAt(
        DateTime(2026, 12, 10, 10),
        reportCart(rum(), 1),
        payments: const [SalePayment(method: PaymentMethod.tab, amount: 3200)],
        customerId: 'customer-1',
      );
      await till.tab.recordPayment(
        customerId: 'customer-1',
        amount: 1000,
        method: PaymentMethod.cash,
        sessionId: 'report-session-1',
        userId: 'user-admin',
        occurredAt: clock.current.millisecondsSinceEpoch,
      );

      final figures = await december();

      expect(figures.sold, 3200);
      expect(figures.salesCount, 1);
    },
  );

  group('BR-61: gross profit and margin', () {
    test('should be over the lines with a cost, and say what sold with '
        'none', () async {
      await sql(
        "UPDATE products SET average_cost = 0 WHERE id = 'prod-pilsen'",
      );
      // 3200 that cost 2400, and 450 with no cost.
      await till.sellAt(DateTime(2026, 12, 10, 10), reportCart(rum(), 1));
      await till.sellAt(
        DateTime(2026, 12, 10, 11),
        reportCart(pilsenBottle(), 1),
      );

      final figures = await december();

      expect(figures.grossProfit, 800);
      expect(figures.marginPercent, 25);
      expect(figures.soldWithoutCost, 450);
      expect(figures.sold, 3650);
    });

    test('should be negative for what sold under its cost', () async {
      await sql(
        "UPDATE products SET average_cost = 4000 WHERE id = 'prod-rum'",
      );
      await till.sellAt(DateTime(2026, 12, 10, 10), reportCart(rum(), 1));

      final figures = await december();

      expect(figures.grossProfit, -800);
      expect(figures.marginPercent, -25);
    });

    test('should be nothing with no line with a cost', () async {
      await sql('UPDATE products SET average_cost = 0');
      await till.sellAt(DateTime(2026, 12, 10, 10), reportCart(rum(), 1));

      final report = await read(ReportPeriodKind.month, today);

      expect(report.figures.grossProfit, isNull);
      expect(report.figures.marginPercent, isNull);
      expect(report.figures.soldWithoutCost, 3200);
      expect(report.days[9].grossProfit, isNull);
      expect(report.bestSellers.single.grossProfit, isNull);
    });
  });

  test('BR-16, BR-18: should count the chilled surcharge once per packaging, '
      'a crate once', () async {
    // 2 crates at 300 and 3 bottles at 50; an ambient one adds nothing.
    await till.sellAt(
      DateTime(2026, 12, 10, 10),
      reportCart(pilsenCrate(), 2, isChilled: true),
    );
    await till.sellAt(
      DateTime(2026, 12, 10, 11),
      reportCart(pilsenBottle(), 3, isChilled: true),
    );
    await till.sellAt(
      DateTime(2026, 12, 10, 12),
      reportCart(pilsenBottle(), 1),
    );

    final figures = await december();

    expect(figures.chilledRevenue, 750);
    // 24 + 3 + 1 bottles at 50 and 2 crates at 1000.
    expect(figures.depositsCollected, 3400);
    expect(figures.sold, 2 * 4800 + 3 * 500 + 450);
  });

  test('should give every day of the week up to today, the ones with no sales '
      'at zero', () async {
    await till.sellAt(DateTime(2026, 12, 7, 10), reportCart(rum(), 1));
    await till.sellAt(DateTime(2026, 12, 9, 10), reportCart(rum(), 1));
    await till.sellAt(DateTime(2026, 12, 10, 1), reportCart(rum(), 1));

    final report = await read(
      ReportPeriodKind.week,
      DateTime(2026, 12, 9),
      seenOn: DateTime(2026, 12, 10),
    );

    expect(
      report.days.map((d) => (d.day, d.salesCount, d.sold, d.grossProfit)),
      [
        (DateTime(2026, 12, 7), 1, 3200, 800),
        (DateTime(2026, 12, 8), 0, 0, null),
        (DateTime(2026, 12, 9), 2, 6400, 1600),
        (DateTime(2026, 12, 10), 0, 0, null),
      ],
    );
  });

  group('best sellers', () {
    test('should be one row per product under its latest name, units in base '
        'units', () async {
      await till.sellAt(
        DateTime(2026, 12, 9, 10),
        reportCart(pilsenBottle(), 2),
      );
      await sql(
        "UPDATE products SET name = 'Pilsen grande' WHERE id = 'prod-pilsen'",
      );
      // The cart still carries the old name; the sale reads the new one.
      await till.sellAt(
        DateTime(2026, 12, 10, 10),
        reportCart(pilsenCrate(), 1),
      );

      final report = await read(ReportPeriodKind.month, today);

      expect(report.bestSellers, const [
        BestSeller(
          productId: 'prod-pilsen',
          name: 'Pilsen grande',
          units: 14,
          sold: 5400,
          grossProfit: 5400 - 14 * 310,
        ),
      ]);
    });

    test('BR-100: no price, cost or name of the product changes a '
        'figure', () async {
      await till.sellAt(
        DateTime(2026, 12, 10, 10),
        reportCart(pilsenBottle(), 2, isChilled: true),
      );
      final before = await read(ReportPeriodKind.month, today);

      await sql(
        "UPDATE products SET name = 'Otro', average_cost = 1 "
        "WHERE id = 'prod-pilsen'",
      );
      await sql(
        'UPDATE packagings SET price = 9999, chilled_surcharge = 999 '
        "WHERE product_id = 'prod-pilsen'",
      );
      final after = await read(ReportPeriodKind.month, today);

      expect(after.figures, before.figures);
      expect(after.days, before.days);
      expect(after.bestSellers, before.bestSellers);
    });

    test(
      'should put the most units first, then by name, accents aside',
      () async {
        await till.sellAt(DateTime(2026, 12, 10, 10), reportCart(rum(), 2));
        await till.sellAt(
          DateTime(2026, 12, 10, 11),
          reportCart(pilsenBottle(), 2),
        );
        await till.sellAt(
          DateTime(2026, 12, 11, 10),
          reportCart(pilsenBottle(), 1),
        );

        var names = (await read(
          ReportPeriodKind.day,
          DateTime(2026, 12, 10),
        )).bestSellers.map((s) => s.productId);
        expect(names, ['prod-pilsen', 'prod-rum']);

        await sql(
          "UPDATE sale_lines SET product_name = 'Ámbar' "
          "WHERE product_id = 'prod-rum'",
        );
        names = (await read(
          ReportPeriodKind.day,
          DateTime(2026, 12, 10),
        )).bestSellers.map((s) => s.productId);
        expect(names, ['prod-rum', 'prod-pilsen']);

        names = (await read(
          ReportPeriodKind.month,
          today,
        )).bestSellers.map((s) => s.productId);
        expect(names, ['prod-pilsen', 'prod-rum']);
      },
    );
  });

  group('products with no sale in the last 30 business days', () {
    Future<List<(String, int, DateTime?)>> nonMoving() async => [
      for (final row in (await read(ReportPeriodKind.day, today)).nonMoving)
        (row.productId, row.stock, row.lastSaleDay),
    ];

    test('should leave out one sold on the 30th day back, and list one sold '
        'the day before with that day', () async {
      // 1 December is the 30th business day up to the 30th; 04:00 of that
      // date still belongs to 30 November.
      await till.sellAt(DateTime(2026, 12, 1, 4), reportCart(rum(), 1));
      await till.sellAt(
        DateTime(2026, 12, 1, 6),
        reportCart(pilsenBottle(), 1),
      );

      expect(await nonMoving(), [('prod-rum', 11, DateTime(2026, 11, 30))]);
    });

    test('should list what only has a voided sale, and what never sold, most '
        'stock first and then by name', () async {
      final voided = await till.sellAt(
        DateTime(2026, 12, 20, 10),
        reportCart(rum(), 1),
      );
      await till.voidSale(voided);
      // Created today, so newer than 30 days.
      await sql(
        'INSERT INTO products (id, created_at, updated_at, name, category_id, '
        "current_stock) VALUES ('prod-new', ${today.millisecondsSinceEpoch}, "
        "${today.millisecondsSinceEpoch}, 'Ánis', 'cat-1', 12)",
      );

      // The returnables and the inactive product are not listed.
      expect(await nonMoving(), [
        ('prod-pilsen', 96, null),
        ('prod-new', 12, null),
        ('prod-rum', 12, null),
      ]);
    });

    test('should not change with the period', () async {
      final day = await read(ReportPeriodKind.day, DateTime(2026, 11, 2));
      final month = await read(ReportPeriodKind.month, today);

      expect(day.nonMoving, month.nonMoving);
      expect(day.nonMoving, hasLength(2));
    });
  });

  group('sales by payment method', () {
    Future<List<(PaymentMethod, int)>> payments() async => [
      for (final row in (await read(ReportPeriodKind.month, today)).payments)
        (row.method, row.amount),
    ];

    test('BR-22, BR-81, BR-103: should add up what completed sales were paid '
        'with, deposits included, and no payment of a tab', () async {
      await insertTestCustomer(database);
      // 3200 in two methods, 450 of beer with a 50 deposit, 3200 on a tab.
      await till.sellAt(
        DateTime(2026, 12, 10, 10),
        reportCart(rum(), 1),
        payments: const [
          SalePayment(method: PaymentMethod.yape, amount: 1200),
          SalePayment(method: PaymentMethod.cash, amount: 2000),
        ],
      );
      await till.sellAt(
        DateTime(2026, 12, 10, 11),
        reportCart(pilsenBottle(), 1),
      );
      await till.sellAt(
        DateTime(2026, 12, 10, 12),
        reportCart(rum(), 1),
        payments: const [SalePayment(method: PaymentMethod.tab, amount: 3200)],
        customerId: 'customer-1',
      );
      await till.tab.recordPayment(
        customerId: 'customer-1',
        amount: 1000,
        method: PaymentMethod.plin,
        sessionId: 'report-session-3',
        userId: 'user-admin',
        occurredAt: clock.current.millisecondsSinceEpoch,
      );
      final voided = await till.sellAt(
        DateTime(2026, 12, 10, 13),
        reportCart(rum(), 1),
        payments: const [SalePayment(method: PaymentMethod.card, amount: 3200)],
      );
      await till.voidSale(voided);

      expect(await payments(), [
        (PaymentMethod.cash, 2500),
        (PaymentMethod.yape, 1200),
        (PaymentMethod.plin, 0),
        (PaymentMethod.card, 0),
        (PaymentMethod.tab, 3200),
      ]);
      final report = await read(ReportPeriodKind.month, today);
      expect(report.paymentsTotal, 6900);
      expect(
        report.paymentsTotal,
        report.figures.sold + report.figures.depositsCollected,
      );
    });

    test('should list the five at zero, and no hour, with no sales', () async {
      final report = await read(ReportPeriodKind.month, today);

      expect(
        [for (final row in report.payments) (row.method, row.amount)],
        [for (final method in PaymentMethod.values) (method, 0)],
      );
      expect(report.paymentsTotal, 0);
      expect(report.hours, isEmpty);
    });
  });

  group('sales by hour', () {
    Future<List<(int, int, int)>> hours(DateTime month) async => [
      for (final row in (await read(ReportPeriodKind.month, month)).hours)
        (row.hour, row.salesCount, row.sold),
    ];

    test('should add up each clock hour of the period with a sale, from the '
        'cutoff on, deposits left out', () async {
      await till.sellAt(DateTime(2026, 12, 10, 23, 59), reportCart(rum(), 1));
      await till.sellAt(DateTime(2026, 12, 11, 0, 5), reportCart(rum(), 1));
      await till.sellAt(
        DateTime(2026, 12, 11, 10),
        reportCart(pilsenBottle(), 1),
      );
      await till.sellAt(DateTime(2026, 12, 12, 10, 45), reportCart(rum(), 1));
      final voided = await till.sellAt(
        DateTime(2026, 12, 12, 15),
        reportCart(rum(), 1),
      );
      await till.voidSale(voided);

      expect(await hours(DateTime(2026, 12)), [
        (10, 2, 3650),
        (23, 1, 3200),
        (0, 1, 3200),
      ]);
    });

    test('BR-10: should count a sale at 00:30 on the 1st in the month '
        'before', () async {
      await till.sellAt(DateTime(2026, 12, 1, 0, 30), reportCart(rum(), 1));

      expect(await hours(DateTime(2026, 11)), [(0, 1, 3200)]);
      expect(await hours(DateTime(2026, 12)), isEmpty);
    });

    test('should start at midnight when the store\'s day does', () async {
      await sql(
        'INSERT INTO store (id, created_at, updated_at, trade_name, ruc, '
        'address, nrus_category, cutoff_hour) VALUES '
        "('store', 1, 1, 'Licorería Demo', '00000000000', "
        "'Av. Ficticia 123', '2', 0)",
      );
      await till.sellAt(DateTime(2026, 12, 11, 0, 5), reportCart(rum(), 1));
      await till.sellAt(DateTime(2026, 12, 11, 23), reportCart(rum(), 1));

      expect(await hours(DateTime(2026, 12)), [(0, 1, 3200), (23, 1, 3200)]);
    });
  });

  group('BR-102: voided sales', () {
    test('should list each on the business day it was made, at its own time, '
        'the newest first', () async {
      await insertTestUser(database, id: 'user-luis', name: 'Luis');
      final first = await till.sellAt(
        DateTime(2026, 12, 9, 18),
        reportCart(rum(), 1),
      );
      await till.voidSale(first);
      // 00:30 on the 10th is still the 9th. 450 of beer and a 50 deposit.
      final afterMidnight = await till.sellAt(
        DateTime(2026, 12, 10, 0, 30),
        reportCart(pilsenBottle(), 1),
      );
      await till.voidSale(afterMidnight, userId: 'user-luis');
      await till.sellAt(DateTime(2026, 12, 9, 12), reportCart(rum(), 1));

      final report = await read(ReportPeriodKind.day, DateTime(2026, 12, 9));

      expect(report.voidedSales, [
        VoidedSale(
          id: afterMidnight.id,
          receiptNumber: 2,
          occurredAt: DateTime(2026, 12, 10, 0, 30),
          total: 500,
          reason: 'Se equivocó',
          voidedByName: 'Luis',
        ),
        VoidedSale(
          id: first.id,
          receiptNumber: 1,
          occurredAt: DateTime(2026, 12, 9, 18),
          total: 3200,
          reason: 'Se equivocó',
          voidedByName: 'Rosa',
        ),
      ]);
      expect(
        (await read(ReportPeriodKind.day, DateTime(2026, 12, 10))).voidedSales,
        isEmpty,
      );
    });

    test('should go by when the sale was made, not voided', () async {
      // Made and voided on one business day, which the store then moved to
      // start between the two.
      await sql(
        'INSERT INTO store (id, created_at, updated_at, trade_name, ruc, '
        'address, nrus_category, cutoff_hour) VALUES '
        "('store', 1, 1, 'Licorería Demo', '00000000000', "
        "'Av. Ficticia 123', '2', 360)",
      );
      final sale = await till.sellAt(
        DateTime(2026, 12, 1, 4, 50),
        reportCart(rum(), 1),
      );
      clock.current = DateTime(2026, 12, 1, 5, 10);
      await till.voidSale(sale);
      await sql('UPDATE store SET cutoff_hour = 300');

      final november = await read(ReportPeriodKind.month, DateTime(2026, 11));

      expect(november.voidedSales.single.receiptNumber, 1);
      expect((await read(ReportPeriodKind.month, today)).voidedSales, isEmpty);
    });

    test('should put the highest number first at the same time', () async {
      final at = DateTime(2026, 12, 9, 18);
      for (var i = 0; i < 2; i++) {
        await till.voidSale(await till.sellAt(at, reportCart(rum(), 1)));
      }

      final report = await read(ReportPeriodKind.month, today);

      expect([for (final s in report.voidedSales) s.receiptNumber], [2, 1]);
    });
  });

  group('BR-104: stock that left without a sale', () {
    test('should list the three types with what they cost, the newest first, '
        'and their totals', () async {
      await sql(
        "UPDATE products SET average_cost = 0 WHERE id = 'prod-bottle'",
      );
      await till.openSessionAt(DateTime(2026, 12, 10, 9));
      await till.recordExit(StockExitType.shrinkage, 'prod-rum', 2);
      clock.current = DateTime(2026, 12, 10, 10);
      await till.recordExit(StockExitType.ownUse, 'prod-pilsen', 3);
      await till.recordExit(StockExitType.shrinkage, 'prod-bottle', 4);
      clock.current = DateTime(2026, 12, 11, 0, 30);
      await till.recordExit(
        StockExitType.externalWithdrawal,
        'prod-rum',
        1,
        amount: 2900,
      );
      await till.recordExit(StockExitType.externalWithdrawal, 'prod-rum', 1);

      final report = await read(ReportPeriodKind.day, DateTime(2026, 12, 10));

      expect(
        [
          for (final e in report.stockExits)
            (e.type, e.productName, e.units, e.cost, e.occurredAt),
        ],
        [
          for (var i = 0; i < 2; i++)
            (
              StockExitType.externalWithdrawal,
              'Ron Cartavio 750ml',
              1,
              2400,
              DateTime(2026, 12, 11, 0, 30),
            ),
          (
            StockExitType.shrinkage,
            'Botella 650ml retornable',
            4,
            null,
            DateTime(2026, 12, 10, 10),
          ),
          (
            StockExitType.ownUse,
            'Cerveza Pilsen 650ml retornable',
            3,
            930,
            DateTime(2026, 12, 10, 10),
          ),
          (
            StockExitType.shrinkage,
            'Ron Cartavio 750ml',
            2,
            4800,
            DateTime(2026, 12, 10, 9),
          ),
        ],
      );
      expect(report.stockExits.first.reason, 'Se rompió');
      expect(
        report.exitTotals,
        const StockExitTotals(
          shrinkageCost: 4800,
          ownUseCost: 930,
          externalWithdrawalCost: 4800,
          cashReceived: 2900,
        ),
      );
    });

    test('should leave out a stocktake, a sale, a void, a purchase and the '
        'empties handed for it', () async {
      final sale = await till.sellAt(
        DateTime(2026, 12, 10, 10),
        reportCart(pilsenBottle(), 1),
      );
      await till.voidSale(sale);
      await till.catalog.recordStocktake('prod-rum', 5);
      await till.catalog.recordStocktake('prod-rum', 3);
      await PurchasesLocalDataSource(
        database,
        clock,
        OutboxWriter(database, clock),
        till.inventory,
      ).recordPurchase(
        lines: const [
          PurchaseLine(
            productId: 'prod-pilsen',
            packagingId: 'pack-pilsen-crate',
            factor: 12,
            packs: 1,
            costPerPack: 3600,
          ),
        ],
        documentType: PurchaseDocumentType.none,
        documentNumber: null,
        userId: 'user-admin',
        authorizedByUserId: null,
        supplierId: null,
        handedReturnables: const [
          HandedReturnable(
            returnableProductId: 'prod-bottle',
            carried: 12,
            count: 12,
          ),
          HandedReturnable(
            returnableProductId: 'prod-crate',
            carried: 1,
            count: 1,
          ),
        ],
      );

      final report = await read(ReportPeriodKind.month, today);

      expect(report.stockExits, isEmpty);
      expect(report.exitTotals, noExits);
    });

    test('BR-10: should count one at 00:30 on the 1st in the month '
        'before', () async {
      await till.openSessionAt(DateTime(2026, 12, 1, 0, 30));
      await till.recordExit(
        StockExitType.externalWithdrawal,
        'prod-rum',
        1,
        amount: 2900,
      );

      final november = await read(ReportPeriodKind.month, DateTime(2026, 11));
      final december = await read(ReportPeriodKind.month, today);

      expect(november.stockExits, hasLength(1));
      expect(november.exitTotals.externalWithdrawalCost, 2400);
      expect(november.exitTotals.cashReceived, 2900);
      expect(december.stockExits, isEmpty);
      expect(december.exitTotals, noExits);
    });

    test('BR-100: should show the product\'s name today, also of an inactive '
        'one, and the cost of then', () async {
      await till.openSessionAt(DateTime(2026, 12, 10, 9));
      await till.recordExit(StockExitType.shrinkage, 'prod-rum', 2);
      await sql(
        "UPDATE products SET name = 'Ron nuevo', average_cost = 1, "
        "is_active = 0, deleted_at = 5 WHERE id = 'prod-rum'",
      );

      final exit = (await read(
        ReportPeriodKind.month,
        today,
      )).stockExits.single;

      expect(exit.productName, 'Ron nuevo');
      expect(exit.cost, 4800);
    });
  });

  test('should give today\'s business day with the cutoff', () async {
    clock.current = DateTime(2026, 12, 11, 0, 30);

    expect(await dataSource.businessToday(), DateTime(2026, 12, 10));
  });
}
