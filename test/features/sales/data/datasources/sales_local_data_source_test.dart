import 'dart:convert';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/datasources/boleta_local_data_source.dart';
import 'package:licoreria_system/core/datasources/cash_session_local_data_source.dart';
import 'package:licoreria_system/core/datasources/inventory_local_data_source.dart';
import 'package:licoreria_system/core/datasources/tab_local_data_source.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/features/sales/data/datasources/sales_local_data_source.dart';
import 'package:licoreria_system/features/sales/domain/entities/recorded_sale.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_status.dart';
import 'package:licoreria_system/features/sales/domain/entities/sellable_packaging.dart';
import 'package:licoreria_system/features/sales/domain/entities/selling_status.dart';

import '../../../../support/customers_fixtures.dart';
import '../../../../support/fake_clock.dart';
import '../../../../support/sales_fixtures.dart';
import '../../../../support/test_database.dart';

/// The sale's one transaction — BR-21 — against a real in-memory database.
void main() {
  late AppDatabase database;
  late FakeClock clock;
  late SalesLocalDataSource dataSource;

  setUp(() async {
    database = openTestDatabase();
    clock = FakeClock();
    final outbox = OutboxWriter(database, clock);
    dataSource = SalesLocalDataSource(
      database,
      clock,
      outbox,
      InventoryLocalDataSource(database, clock, outbox),
      CashSessionLocalDataSource(database, clock, outbox),
      BoletaLocalDataSource(database),
      TabLocalDataSource(database, clock, outbox),
    );
    await seedSalesCatalog(database);
  });

  tearDown(() => database.close());

  Future<int> stockOf(String productId) async {
    final row = await database
        .customSelect(
          'SELECT current_stock FROM products WHERE id = ?',
          variables: [Variable<String>(productId)],
        )
        .getSingle();
    return row.read<int>('current_stock');
  }

  Future<List<String>> outboxEntities() async {
    final rows = await database.select(database.syncOutboxTable).get();
    return rows.map((row) => row.entity).toList();
  }

  /// Closes session-1 with the [expected] cash in the drawer and opens
  /// session-2, for what belongs to the earlier.
  Future<void> closeAndOpenAnother({required int expected}) async {
    await database.customStatement(
      "UPDATE cash_sessions SET status = 'closed', "
      'closed_at = ${clock.current.millisecondsSinceEpoch}, '
      'expected_amount = $expected, counted_amount = $expected, variance = 0, '
      "closed_by_user_id = 'user-admin'",
    );
    await database.customStatement(
      'INSERT INTO cash_sessions (id, created_at, updated_at, opened_at, '
      "opening_float, status, opened_by_user_id) VALUES ('session-2', 3, 3, "
      "${clock.now().millisecondsSinceEpoch}, 5000, 'open', 'user-admin')",
    );
  }

  List<SalePayment> cash(int amount) => [
    SalePayment(method: PaymentMethod.cash, amount: amount),
  ];

  group('watchSellablePackagings', () {
    test('should list what the counter sells, with each packaging\'s deposits '
        '(BR-30, BR-31)', () async {
      // Act
      final packagings = await dataSource.watchSellablePackagings().first;

      // Assert
      // Returnables, the inactive product and the purchase-only box are not
      // sold over the counter.
      expect(packagings.map((p) => p.packagingId), [
        'pack-pilsen-unit',
        'pack-pilsen-crate',
        'pack-rum',
      ]);
      final crate = packagings[1];
      expect(crate, pilsenCrate());
      expect(crate.deposits.map((d) => (d.returnableProductId, d.quantity)), [
        ('prod-bottle', 12),
        ('prod-crate', 1),
      ]);
      expect(packagings.last, rum());
    });

    test('should put a product whose name starts with an accent in its place, '
        'its packagings together', () async {
      // Arrange
      await database.customStatement(
        "UPDATE products SET name = 'Ámbar' WHERE id = 'prod-rum'",
      );

      // Act
      final packagings = await dataSource.watchSellablePackagings().first;

      // Assert
      expect(packagings.map((p) => p.packagingId), [
        'pack-rum',
        'pack-pilsen-unit',
        'pack-pilsen-crate',
      ]);
    });

    test('should re-emit with the new stock after a sale (BR-23 warning '
        'follows the stock)', () async {
      // Arrange
      await openSalesSession(database);
      final emissions = dataSource
          .watchSellablePackagings()
          .map((list) => list.firstWhere((p) => p.productId == 'prod-rum'))
          .map((rum) => rum.currentStock);
      final seen = <int>[];
      final subscription = emissions.listen(seen.add);
      await pumpEventQueue();

      // Act
      await dataSource.recordSale(
        cart: cartOf([(rum(), 2)]),
        customerId: null,
        payments: cash(6400),
        userId: 'user-admin',
        boleta: null,
      );
      await pumpEventQueue();

      // Assert
      expect(seen.first, 12);
      expect(seen.last, 10);
      await subscription.cancel();
    });

    test('BR-93: should hear a product created from the sale while the '
        'selling status is watched first, as the shell does', () async {
      // Arrange: the status stream subscribes first, as the shell's cash
      // chip does. Both used to share one drift stream (2026-12-10).
      final status = dataSource.watchSellingStatus().listen((_) {});
      await pumpEventQueue();
      final seen = <List<String>>[];
      final subscription = dataSource
          .watchSellablePackagings()
          .map((list) => [for (final p in list) p.packagingId])
          .listen(seen.add);
      await pumpEventQueue();

      // Act: what quick add writes.
      await database.customInsert(
        'INSERT INTO products (id, created_at, updated_at, name, category_id) '
        "VALUES ('prod-new', 1, 1, 'Producto nuevo', 'cat-1')",
        updates: {database.productsTable},
      );
      await database.customInsert(
        'INSERT INTO packagings (id, created_at, updated_at, product_id, '
        'name, factor, barcode, price, type, is_default) VALUES '
        "('pack-new', 1, 1, 'prod-new', 'Unidad', 1, '7759999998888', 500, "
        "'both', 1)",
        updates: {database.packagingsTable},
      );
      await pumpEventQueue();

      // Assert
      expect(seen.last, contains('pack-new'));
      await subscription.cancel();
      await status.cancel();
    });
  });

  group('watchSellingStatus', () {
    test('BR-20: should say there is no open session', () async {
      expect(
        await dataSource.watchSellingStatus().first,
        const SellingStatus.noOpenSession(),
      );
    });

    test('should say selling is open with a session of today', () async {
      await openSalesSession(database);
      expect(
        await dataSource.watchSellingStatus().first,
        const SellingStatus.open(),
      );
    });

    test('BR-76: should say the open session is from an earlier day', () async {
      // Arrange
      await openSalesSession(
        database,
        openedAt: DateTime(2026, 12, 9, 10).millisecondsSinceEpoch,
      );

      // Act & Assert
      expect(
        await dataSource.watchSellingStatus().first,
        SellingStatus.earlierDaySession(
          businessDay: DateTime(2026, 12, 9),
          daysBehind: 1,
        ),
      );
    });
  });

  group('recordSale', () {
    test('BR-21: should record the sale, its lines, payments, stock and cash '
        'movements and outbox rows together', () async {
      // Arrange
      await openSalesSession(database);
      // A chilled crate, 8 of its 12 bottles and no crate handed back.
      final cart = cartOf([(pilsenCrate(), 1), (rum(), 1)])
          .toggleChilled(0)
          .setExchanged(0, {'prod-bottle': 8});
      // 4800 crate chilled + 3200 rum + 4 × 50 bottles + 1000 crate.
      expect(cart.total, 9200);

      // Act
      final sale = await dataSource.recordSale(
        cart: cart,
        customerId: null,
        payments: cash(9200),
        userId: 'user-admin',
        boleta: null,
      );

      // Assert
      final saleRow = await database.select(database.salesTable).getSingle();
      expect(saleRow.id, sale.id);
      expect(saleRow.receiptNumber, 1);
      expect(saleRow.total, 9200);
      expect(saleRow.subtotal, 9200);
      expect(saleRow.cashSessionId, 'session-1');
      expect(saleRow.userId, 'user-admin');
      expect(saleRow.issuedDocument, 'none');
      expect(saleRow.status, 'completed');
      expect(saleRow.occurredAt, tenAm.millisecondsSinceEpoch);

      final lines = await database.select(database.saleLinesTable).get();
      expect(lines, hasLength(4));
      final crateLine = lines.singleWhere(
        (l) => l.packagingId == 'pack-pilsen-crate',
      );
      expect(crateLine.productName, 'Cerveza Pilsen 650ml retornable');
      expect(crateLine.packagingName, 'Jaba x12');
      expect(crateLine.factor, 12);
      expect(crateLine.baseQuantity, 12);
      expect(crateLine.unitPrice, 4500);
      expect(crateLine.isChilled, isTrue);
      expect(crateLine.appliedChilledSurcharge, 300);
      expect(crateLine.subtotal, 4800);
      expect(crateLine.baseUnitCost, 310);
      expect(crateLine.isReturnableLine, isFalse);

      // BR-35: one deposit line per returnable type.
      final bottleLine = lines.singleWhere((l) => l.productId == 'prod-bottle');
      expect(bottleLine.isReturnableLine, isTrue);
      expect(bottleLine.packagingId, 'pack-bottle');
      expect(bottleLine.packagingQuantity, 4);
      expect(bottleLine.unitPrice, 50);
      expect(bottleLine.subtotal, 200);
      final crateDepositLine = lines.singleWhere(
        (l) => l.productId == 'prod-crate',
      );
      expect(crateDepositLine.packagingQuantity, 1);
      expect(crateDepositLine.subtotal, 1000);

      // INV-10: the payments add up to the total.
      final payments = await database.select(database.salePaymentsTable).get();
      expect(payments.single.method, 'cash');
      expect(payments.single.amount, 9200);

      final cashMovement = await database
          .select(database.cashMovementsTable)
          .getSingle();
      expect(cashMovement.amount, 9200);
      expect(cashMovement.saleId, sale.id);
      expect(cashMovement.cashSessionId, 'session-1');
      expect(cashMovement.userId, 'user-admin');

      expect(
        await outboxEntities(),
        unorderedEquals([
          'sales',
          ...List.filled(4, 'sale_lines'),
          ...List.filled(3, 'stock_movements'),
          'sale_payments',
          'cash_movements',
        ]),
      );
    });

    test('BR-32: should take the contents out and bring in only the empties '
        'received; the deposits charged move no returnable', () async {
      // Arrange
      await openSalesSession(database);
      final cart = cartOf([(pilsenCrate(), 1)])
          .setExchanged(0, {'prod-bottle': 8});

      // Act
      final sale = await dataSource.recordSale(
        cart: cart,
        customerId: null,
        payments: cash(cart.total),
        userId: 'user-admin',
        boleta: null,
      );

      // Assert
      expect(await stockOf('prod-pilsen'), 96 - 12);
      expect(await stockOf('prod-bottle'), 240 + 8);
      expect(await stockOf('prod-crate'), 20);
      final movements = await database
          .select(database.stockMovementsTable)
          .get();
      expect(
        movements.map((m) => (m.productId, m.baseQuantity, m.type)),
        unorderedEquals([
          ('prod-pilsen', -12, 'sale'),
          ('prod-bottle', 8, 'sale'),
        ]),
      );
      for (final movement in movements) {
        expect(movement.referenceType, 'sale');
        expect(movement.referenceId, sale.id);
      }
    });

    test('BR-32: a full exchange charges no deposit and brings every empty '
        'in', () async {
      // Arrange
      await openSalesSession(database);
      final cart = cartOf([(pilsenCrate(), 1)])
          .setExchanged(0, {'prod-bottle': 12, 'prod-crate': 1});

      // Act
      await dataSource.recordSale(
        cart: cart,
        customerId: null,
        payments: cash(4500),
        userId: 'user-admin',
        boleta: null,
      );

      // Assert
      final lines = await database.select(database.saleLinesTable).get();
      expect(lines.where((l) => l.isReturnableLine), isEmpty);
      expect(await stockOf('prod-bottle'), 252);
      expect(await stockOf('prod-crate'), 21);
    });

    test('INV-12, BR-25: should number receipts one after another', () async {
      // Arrange
      await openSalesSession(database);

      // Act
      final first = await dataSource.recordSale(
        cart: cartOf([(rum(), 1)]),
        customerId: null,
        payments: cash(3200),
        userId: 'user-admin',
        boleta: null,
      );
      final second = await dataSource.recordSale(
        cart: cartOf([(rum(), 1)]),
        customerId: null,
        payments: cash(3200),
        userId: 'user-admin',
        boleta: null,
      );

      // Assert
      expect(first.receiptNumber, 1);
      expect(second.receiptNumber, 2);
    });

    test('INV-12: a voided sale does not free its receipt number', () async {
      // Arrange
      await openSalesSession(database);
      final first = await dataSource.recordSale(
        cart: cartOf([(rum(), 1)]),
        customerId: null,
        payments: cash(3200),
        userId: 'user-admin',
        boleta: null,
      );
      await dataSource.voidSale(
        saleId: first.id,
        reason: 'Error',
        userId: 'user-admin',
        mayVoidOthers: true,
        allowOverdraw: false,
      );

      // Act
      final next = await dataSource.recordSale(
        cart: cartOf([(rum(), 1)]),
        customerId: null,
        payments: cash(3200),
        userId: 'user-admin',
        boleta: null,
      );

      // Assert
      // BR-25: gaps are normal; reuse is not.
      expect(next.receiptNumber, 2);
    });

    test(
      'INV-10: rejects a sale whose payments do not match the total',
      () async {
        // Arrange
        await openSalesSession(database);

        // Act
        final attempt = dataSource.recordSale(
          cart: cartOf([(rum(), 1)]),
          customerId: null,
          payments: cash(3000),
          userId: 'user-admin',
          boleta: null,
        );

        // Assert
        await expectLater(
          attempt,
          throwsA(isA<AppError>().having((e) => e.code, 'code', 'INV-10')),
        );
        expect(await database.select(database.salesTable).get(), isEmpty);
        expect(await outboxEntities(), isEmpty);
      },
    );

    test('INV-10: accepts a mixed payment that sums exactly', () async {
      // Arrange
      await openSalesSession(database);

      // Act
      await dataSource.recordSale(
        cart: cartOf([(rum(), 1)]),
        customerId: null,
        payments: const [
          SalePayment(method: PaymentMethod.cash, amount: 1200),
          SalePayment(method: PaymentMethod.yape, amount: 1000),
          SalePayment(method: PaymentMethod.card, amount: 1000),
        ],
        userId: 'user-admin',
        boleta: null,
      );

      // Assert
      final payments = await database.select(database.salePaymentsTable).get();
      expect(payments.fold(0, (sum, p) => sum + p.amount), 3200);
      expect(payments, hasLength(3));
    });

    test('BR-71: a sale paid by Yape writes no cash movement', () async {
      // Arrange
      await openSalesSession(database);

      // Act
      await dataSource.recordSale(
        cart: cartOf([(rum(), 1)]),
        customerId: null,
        payments: const [SalePayment(method: PaymentMethod.yape, amount: 3200)],
        userId: 'user-admin',
        boleta: null,
      );

      // Assert
      expect(await database.select(database.cashMovementsTable).get(), isEmpty);
      final payment = await database
          .select(database.salePaymentsTable)
          .getSingle();
      expect(payment.method, 'yape');
    });

    test('BR-22: a mixed payment records each method and only the cash part '
        'in the drawer', () async {
      // Arrange
      await openSalesSession(database);

      // Act
      await dataSource.recordSale(
        cart: cartOf([(rum(), 2)]),
        customerId: null,
        payments: const [
          SalePayment(method: PaymentMethod.cash, amount: 2000),
          SalePayment(method: PaymentMethod.plin, amount: 4400),
        ],
        userId: 'user-admin',
        boleta: null,
      );

      // Assert
      final payments = await database.select(database.salePaymentsTable).get();
      expect(
        payments.map((p) => (p.method, p.amount)),
        unorderedEquals([('cash', 2000), ('plin', 4400)]),
      );
      final movement = await database
          .select(database.cashMovementsTable)
          .getSingle();
      expect(movement.amount, 2000);
    });

    test(
      'BR-23: should sell more than the stock and leave it negative',
      () async {
        // Arrange
        await openSalesSession(database);

        // Act
        await dataSource.recordSale(
          cart: cartOf([(rum(), 15)]),
          customerId: null,
          payments: cash(48000),
          userId: 'user-admin',
          boleta: null,
        );

        // Assert
        expect(await stockOf('prod-rum'), -3);
      },
    );

    test('INV-11: rejects recording a sale with no open session', () async {
      // Act
      final attempt = dataSource.recordSale(
        cart: cartOf([(rum(), 1)]),
        customerId: null,
        payments: cash(3200),
        userId: 'user-admin',
        boleta: null,
      );

      // Assert
      await expectLater(
        attempt,
        throwsA(isA<AppError>().having((e) => e.code, 'code', 'BR-20')),
      );
      expect(await database.select(database.salesTable).get(), isEmpty);
      expect(await outboxEntities(), isEmpty);
      expect(await stockOf('prod-rum'), 12);
    });

    test(
      'BR-76: should refuse a sale on a session from an earlier day',
      () async {
        // Arrange
        await openSalesSession(
          database,
          openedAt: DateTime(2026, 12, 9, 10).millisecondsSinceEpoch,
        );

        // Act
        final attempt = dataSource.recordSale(
          cart: cartOf([(rum(), 1)]),
          customerId: null,
          payments: cash(3200),
          userId: 'user-admin',
          boleta: null,
        );

        // Assert
        await expectLater(
          attempt,
          throwsA(isA<AppError>().having((e) => e.code, 'code', 'BR-76')),
        );
        expect(await database.select(database.salesTable).get(), isEmpty);
      },
    );

    group('PR #10 review, B1: the catalog as it is at checkout', () {
      Future<void> expectNothingWritten() async {
        expect(await database.select(database.salesTable).get(), isEmpty);
        expect(await database.select(database.saleLinesTable).get(), isEmpty);
        expect(await outboxEntities(), isEmpty);
        expect(await stockOf('prod-rum'), 12);
      }

      test('a price changed since the cart was built is refused', () async {
        // Arrange
        await openSalesSession(database);
        await database.customStatement(
          "UPDATE packagings SET price = 3500 WHERE id = 'pack-rum'",
        );

        // Act
        final attempt = dataSource.recordSale(
          cart: cartOf([(rum(), 1)]),
          customerId: null,
          payments: cash(3200),
          userId: 'user-admin',
          boleta: null,
        );

        // Assert
        await expectLater(
          attempt,
          throwsA(
            isA<AppError>()
                .having((e) => e.code, 'code', 'price-changed')
                .having(
                  (e) => e.message,
                  'message',
                  'El precio de Ron Cartavio 750ml acaba de cambiar. Revisa '
                      'el total y vuelve a cobrar.',
                ),
          ),
        );
        await expectNothingWritten();
      });

      test('a packaging deactivated since is refused', () async {
        // Arrange
        await openSalesSession(database);
        await database.customStatement(
          "UPDATE packagings SET is_active = 0 WHERE id = 'pack-rum'",
        );

        // Act
        final attempt = dataSource.recordSale(
          cart: cartOf([(rum(), 1)]),
          customerId: null,
          payments: cash(3200),
          userId: 'user-admin',
          boleta: null,
        );

        // Assert
        await expectLater(
          attempt,
          throwsA(isA<AppError>().having((e) => e.code, 'code', 'unavailable')),
        );
        await expectNothingWritten();
      });

      test('a product deleted since is refused', () async {
        // Arrange
        await openSalesSession(database);
        await database.customStatement(
          "UPDATE products SET deleted_at = 1 WHERE id = 'prod-rum'",
        );

        // Act
        final attempt = dataSource.recordSale(
          cart: cartOf([(rum(), 1)]),
          customerId: null,
          payments: cash(3200),
          userId: 'user-admin',
          boleta: null,
        );

        // Assert
        await expectLater(
          attempt,
          throwsA(isA<AppError>().having((e) => e.code, 'code', 'unavailable')),
        );
      });

      test(
        'the cost snapshot is the one at checkout, not at the scan',
        () async {
          // Arrange: a purchase moved the average cost after the scan.
          await openSalesSession(database);
          await database.customStatement(
            "UPDATE products SET average_cost = 2600 WHERE id = 'prod-rum'",
          );

          // Act
          await dataSource.recordSale(
            cart: cartOf([(rum(), 1)]),
            customerId: null,
            payments: cash(3200),
            userId: 'user-admin',
            boleta: null,
          );

          // Assert
          final line = await database
              .select(database.saleLinesTable)
              .getSingle();
          expect(line.unitPrice, 3200);
          expect(line.baseUnitCost, 2600);
        },
      );
    });

    test('PR #10 review, suggestion 7: an inactive returnable charges no '
        'deposit', () async {
      // Arrange
      await database.customStatement(
        "UPDATE products SET is_active = 0 WHERE id = 'prod-crate'",
      );

      // Act
      final packagings = await dataSource.watchSellablePackagings().first;

      // Assert: the crate carries its bottles only.
      final crate = packagings.singleWhere(
        (p) => p.packagingId == 'pack-pilsen-crate',
      );
      expect(crate.deposits.map((d) => d.returnableProductId), ['prod-bottle']);
    });

    test('BR-21: a failure halfway leaves no sale, line, movement or outbox '
        'row behind', () async {
      // Arrange
      await openSalesSession(database);
      // The payment's insert fails after the sale, its lines and their stock
      // movements were written. (A line for a packaging that does not exist
      // used to be the failure; since the PR #10 review, B1, it is refused
      // before anything is written.)
      await database.customStatement(
        'CREATE TEMP TRIGGER fail_payment BEFORE INSERT ON sale_payments '
        "BEGIN SELECT RAISE(ABORT, 'payment failed'); END",
      );
      final cart = cartOf([(rum(), 1), (pilsenBottle(), 1)]);

      // Act
      final attempt = dataSource.recordSale(
        cart: cart,
        customerId: null,
        payments: cash(cart.total),
        userId: 'user-admin',
        boleta: null,
      );

      // Assert
      await expectLater(attempt, throwsA(isA<AppError>()));
      expect(await database.select(database.salesTable).get(), isEmpty);
      expect(await database.select(database.saleLinesTable).get(), isEmpty);
      expect(
        await database.select(database.stockMovementsTable).get(),
        isEmpty,
      );
      expect(await database.select(database.cashMovementsTable).get(), isEmpty);
      expect(await outboxEntities(), isEmpty);
      expect(await stockOf('prod-rum'), 12);
    });

    test(
      'ADR-0029: the sale\'s outbox payload carries the whole row',
      () async {
        // Arrange
        await openSalesSession(database);

        // Act
        final sale = await dataSource.recordSale(
          cart: cartOf([(rum(), 1)]),
          customerId: null,
          payments: cash(3200),
          userId: 'user-admin',
          boleta: null,
        );

        // Assert
        final row = (await database.select(database.syncOutboxTable).get())
            .singleWhere((r) => r.entity == 'sales');
        final payload = jsonDecode(row.payload) as Map<String, Object?>;
        expect(row.entityId, sale.id);
        expect(payload['receiptNumber'], 1);
        expect(payload['total'], 3200);
        expect(payload['cashSessionId'], 'session-1');
        expect(payload['issuedDocument'], 'none');
      },
    );
  });

  group('watchSessionSales — F7', () {
    test('should be null with no session open', () async {
      expect(await dataSource.watchSessionSales().first, isNull);
    });

    test('should list the session\'s sales newest first, with their lines, '
        'payments and who sold them', () async {
      // Arrange
      await openSalesSession(database);
      await dataSource.recordSale(
        cart: cartOf([(rum(), 1)]),
        customerId: null,
        payments: cash(3200),
        userId: 'user-admin',
        boleta: null,
      );
      final cart = cartOf([(pilsenBottle(), 2)]).toggleChilled(0);
      await dataSource.recordSale(
        cart: cart,
        customerId: null,
        payments: [
          const SalePayment(method: PaymentMethod.cash, amount: 500),
          SalePayment(method: PaymentMethod.yape, amount: cart.total - 500),
        ],
        userId: 'user-admin',
        boleta: null,
      );

      // Act
      final listed = (await dataSource.watchSessionSales().first)!;

      // Assert
      expect(listed.sales.map((s) => s.receiptNumber), [2, 1]);
      final newest = listed.sales.first;
      expect(newest.userName, 'Rosa');
      expect(newest.status, SaleStatus.completed);
      expect(newest.payments, [
        const SalePayment(method: PaymentMethod.cash, amount: 500),
        SalePayment(method: PaymentMethod.yape, amount: cart.total - 500),
      ]);
      expect(newest.lines.first.productName, 'Cerveza Pilsen 650ml retornable');
      expect(newest.lines.first.packagingQuantity, 2);
      expect(newest.lines.first.appliedChilledSurcharge, 50);
      expect(newest.lines.last.isReturnableLine, isTrue);
      // 5000 opening float, plus the two cash parts.
      expect(listed.expectedCash, 5000 + 3200 + 500);
    });

    test('should leave out the sales of an earlier session', () async {
      // Arrange
      await openSalesSession(database);
      await dataSource.recordSale(
        cart: cartOf([(rum(), 1)]),
        customerId: null,
        payments: cash(3200),
        userId: 'user-admin',
        boleta: null,
      );
      await closeAndOpenAnother(expected: 5000 + 3200);

      // Act / Assert
      expect((await dataSource.watchSessionSales().first)!.sales, isEmpty);
    });
  });

  group('voidSale — F7, BR-24', () {
    Future<String> sell({
      List<(SellablePackaging, int)>? items,
      List<SalePayment>? payments,
      String? customerId,
    }) async {
      final cart = cartOf(items ?? [(rum(), 2)]);
      final sale = await dataSource.recordSale(
        cart: cart,
        customerId: customerId,
        payments: payments ?? cash(cart.total),
        userId: 'user-admin',
        boleta: null,
      );
      return sale.id;
    }

    Future<void> voidIt(
      String saleId, {
      bool allowOverdraw = false,
      String userId = 'user-admin',
      bool mayVoidOthers = true,
      String reason = 'Se equivocó de producto',
    }) => dataSource.voidSale(
      saleId: saleId,
      reason: reason,
      userId: userId,
      mayVoidOthers: mayVoidOthers,
      allowOverdraw: allowOverdraw,
    );

    Matcher refusedWith(String code) =>
        throwsA(isA<AppError>().having((e) => e.code, 'code', code));

    test('should mark the sale voided, with the reason, the time and who '
        '(INV-13)', () async {
      // Arrange
      await openSalesSession(database);
      final saleId = await sell();
      clock.current = clock.current.add(const Duration(minutes: 5));

      // Act
      await voidIt(saleId);

      // Assert
      final sale = await database.select(database.salesTable).getSingle();
      expect(sale.status, 'voided');
      expect(sale.voidReason, 'Se equivocó de producto');
      expect(sale.voidedAt, clock.now().millisecondsSinceEpoch);
      expect(sale.voidedByUserId, 'user-admin');
      // BR-25: the number stays.
      expect(sale.receiptNumber, 1);
    });

    test('should put the stock back with a void movement per sale '
        'movement', () async {
      // Arrange
      await openSalesSession(database);
      final saleId = await sell();

      // Act
      await voidIt(saleId);

      // Assert
      expect(await stockOf('prod-rum'), 12);
      final reversal =
          (await database.select(database.stockMovementsTable).get())
              .singleWhere((m) => m.type == 'void');
      expect(reversal.baseQuantity, 2);
      expect(reversal.packagingQuantity, 2);
      expect(reversal.referenceType, 'void');
      expect(reversal.referenceId, saleId);
    });

    test(
      'BR-32: should take back out the empties the sale brought in',
      () async {
        // Arrange
        await openSalesSession(database);
        final cart = cartOf([(pilsenCrate(), 1)])
            .setExchanged(0, {'prod-bottle': 8});
        final sale = await dataSource.recordSale(
          cart: cart,
          customerId: null,
          payments: cash(cart.total),
          userId: 'user-admin',
          boleta: null,
        );

        // Act
        await voidIt(sale.id);

        // Assert
        expect(await stockOf('prod-pilsen'), 96);
        expect(await stockOf('prod-bottle'), 240);
      },
    );

    test('should take the cash part out of the drawer with its reason '
        '(INV-16)', () async {
      // Arrange
      await openSalesSession(database);
      final saleId = await sell(
        payments: const [
          SalePayment(method: PaymentMethod.cash, amount: 4000),
          SalePayment(method: PaymentMethod.yape, amount: 2400),
        ],
      );

      // Act
      await voidIt(saleId);

      // Assert: the Yape part is given back outside the system.
      final reversal =
          (await database.select(database.cashMovementsTable).get())
              .singleWhere((m) => m.saleId == saleId && m.amount < 0);
      expect(reversal.amount, -4000);
      expect(reversal.reason, 'Se equivocó de producto');
      expect(reversal.userId, 'user-admin');
      expect((await dataSource.watchSessionSales().first)!.expectedCash, 5000);
    });

    test('BR-71: a sale paid by Yape moves no cash when voided', () async {
      // Arrange
      await openSalesSession(database);
      final saleId = await sell(
        payments: const [SalePayment(method: PaymentMethod.yape, amount: 6400)],
      );

      // Act
      await voidIt(saleId);

      // Assert
      expect(await database.select(database.cashMovementsTable).get(), isEmpty);
    });

    test('ADR-0029: should write the sale\'s update, each reversal and the '
        'cash movement to the outbox', () async {
      // Arrange
      await openSalesSession(database);
      final saleId = await sell();
      await database.delete(database.syncOutboxTable).go();

      // Act
      await voidIt(saleId);

      // Assert
      final rows = await database.select(database.syncOutboxTable).get();
      expect(rows.map((r) => (r.entity, r.operation)), [
        ('stock_movements', 'insert'),
        ('sales', 'update'),
        ('cash_movements', 'insert'),
      ]);
      final payload = jsonDecode(rows[1].payload) as Map<String, Object?>;
      expect(payload['status'], 'voided');
      expect(payload['voidReason'], 'Se equivocó de producto');
      expect(payload['voidedByUserId'], 'user-admin');
    });

    test('BR-24: a sale already voided is refused', () async {
      // Arrange
      await openSalesSession(database);
      final saleId = await sell();
      await voidIt(saleId);

      // Act / Assert
      await expectLater(voidIt(saleId), refusedWith('BR-24'));
      expect(await stockOf('prod-rum'), 12);
    });

    test('BR-24: a sale of an earlier session is refused', () async {
      // Arrange
      await openSalesSession(database);
      final saleId = await sell();
      await closeAndOpenAnother(expected: 5000 + 6400);

      // Act / Assert
      await expectLater(voidIt(saleId), refusedWith('BR-24'));
    });

    test('BR-20: with no session open it is refused', () async {
      // Arrange
      await openSalesSession(database);
      final saleId = await sell();
      await database.customStatement(
        "UPDATE cash_sessions SET status = 'closed', "
        'closed_at = ${clock.current.millisecondsSinceEpoch}, '
        'expected_amount = 11400, counted_amount = 11400, variance = 0, '
        "closed_by_user_id = 'user-admin'",
      );

      // Act / Assert
      await expectLater(voidIt(saleId), refusedWith('BR-20'));
    });

    test('BR-76: a session of an earlier business day is refused', () async {
      // Arrange
      await openSalesSession(database);
      final saleId = await sell();
      clock.current = DateTime(2026, 12, 11, 9);

      // Act / Assert
      await expectLater(voidIt(saleId), refusedWith('BR-76'));
      expect(
        (await database.select(database.salesTable).getSingle()).status,
        'completed',
      );
    });

    test('BR-77: a cash refund over the expected cash is refused unless '
        'confirmed', () async {
      // Arrange: a withdrawal left less than the sale's cash in the drawer.
      await openSalesSession(database);
      final saleId = await sell();
      await database.customStatement(
        'INSERT INTO cash_movements (id, created_at, updated_at, '
        'cash_session_id, type, amount, reason, occurred_at, user_id) VALUES '
        "('withdrawal-1', 1, 1, 'session-1', 'withdrawal', -10000, "
        "'Pago al proveedor', 1, 'user-admin')",
      );

      // Act / Assert
      await expectLater(
        voidIt(saleId),
        throwsA(
          isA<AppError>()
              .having((e) => e.code, 'code', 'BR-77')
              .having(
                (e) => e.message,
                'message',
                'Según el sistema hay S/ 14.00 en caja. ¿Devolver S/ 64.00 '
                    'igual? La diferencia saldrá en el arqueo.',
              ),
        ),
      );
      await voidIt(saleId, allowOverdraw: true);
      expect(
        (await database.select(database.salesTable).getSingle()).status,
        'voided',
      );
    });

    test('a failure halfway leaves the sale completed and the stock as it '
        'was', () async {
      // Arrange: the cash movement, the last write, fails.
      await openSalesSession(database);
      final saleId = await sell();
      await database.customStatement(
        'CREATE TEMP TRIGGER fail_void BEFORE INSERT ON cash_movements '
        "WHEN NEW.type = 'void' BEGIN SELECT RAISE(ABORT, 'failed'); END",
      );

      final outboxBefore = await database
          .select(database.syncOutboxTable)
          .get();

      // Act
      await expectLater(voidIt(saleId), throwsA(isA<AppError>()));

      // Assert: nothing of the void is left, its reversals and their outbox
      // rows included (PR #11 review, suggestion 10).
      expect(
        (await database.select(database.salesTable).getSingle()).status,
        'completed',
      );
      expect(await stockOf('prod-rum'), 10);
      expect(
        await (database.select(
          database.stockMovementsTable,
        )..where((m) => m.type.equals('void'))).get(),
        isEmpty,
      );
      expect(
        await database.select(database.syncOutboxTable).get(),
        hasLength(outboxBefore.length),
      );
    });

    test('should refuse a sale that does not exist', () async {
      await openSalesSession(database);
      await expectLater(voidIt('sale-gone'), refusedWith('not-found'));
    });

    group('checked against the stored row (PR #11 review, 3 and 4)', () {
      test('BR-110: someone else\'s sale is refused without the permission, '
          'and nothing changes', () async {
        // Arrange: Rosa sold it; Luis, an assistant, tries.
        await openSalesSession(database);
        final saleId = await sell();

        // Act / Assert
        await expectLater(
          voidIt(saleId, userId: 'user-assistant', mayVoidOthers: false),
          refusedWith('BR-110'),
        );
        expect(
          (await database.select(database.salesTable).getSingle()).status,
          'completed',
        );
      });

      test('BR-110: her own sale needs no permission', () async {
        // Arrange
        await openSalesSession(database);
        final saleId = await sell();

        // Act
        await voidIt(saleId, mayVoidOthers: false);

        // Assert
        expect(
          (await database.select(database.salesTable).getSingle()).status,
          'voided',
        );
      });

      test('INV-13: a blank reason is refused, whatever the caller '
          'checked', () async {
        await openSalesSession(database);
        final saleId = await sell();
        await expectLater(voidIt(saleId, reason: '   '), refusedWith('INV-13'));
      });
    });

    test('BR-24: takes the debt of a sale on the tab back, and only its cash '
        'part leaves the drawer', () async {
      // Arrange
      await openSalesSession(database);
      await insertTestCustomer(database);
      final saleId = await sell(
        payments: const [
          SalePayment(method: PaymentMethod.cash, amount: 2000),
          SalePayment(method: PaymentMethod.tab, amount: 4400),
        ],
        customerId: 'customer-1',
      );
      expect(await balanceOf(database), 4400);

      // Act
      await voidIt(saleId);

      // Assert
      expect(await balanceOf(database), 0);
      final charge = await database
          .select(database.tabMovementsTable)
          .getSingle();
      expect(charge.voidedAt, isNotNull);
      expect(charge.voidReason, 'Se equivocó de producto');
      expect((await dataSource.watchSessionSales().first)!.expectedCash, 5000);
      expect(await stockOf('prod-rum'), 12);
    });

    test('BR-24: voided after the customer paid it, the balance is in their '
        'favour', () async {
      // Arrange
      await openSalesSession(database);
      await insertTestCustomer(database);
      final saleId = await sell(
        payments: const [SalePayment(method: PaymentMethod.tab, amount: 6400)],
        customerId: 'customer-1',
      );
      final outbox = OutboxWriter(database, clock);
      await TabLocalDataSource(database, clock, outbox).recordPayment(
        customerId: 'customer-1',
        amount: 1000,
        method: PaymentMethod.yape,
        sessionId: 'session-1',
        userId: 'user-admin',
        occurredAt: clock.current.millisecondsSinceEpoch,
      );

      // Act
      await voidIt(saleId);

      // Assert
      expect(await balanceOf(database), -1000);
    });
  });

  group('recordSale on the tab', () {
    Future<RecordedSale> sellOnTab(
      List<SalePayment> payments, {
      String? customerId = 'customer-1',
    }) => dataSource.recordSale(
      cart: cartOf([(rum(), 1)]),
      customerId: customerId,
      payments: payments,
      userId: 'user-admin',
      boleta: null,
    );

    const allOnTab = [SalePayment(method: PaymentMethod.tab, amount: 3200)];

    setUp(() async {
      await openSalesSession(database);
      await insertTestCustomer(database);
    });

    test('BR-81: the customer owes it and no cash moves', () async {
      // Act
      final sale = await sellOnTab(allOnTab);

      // Assert
      expect(await balanceOf(database), 3200);
      expect(await database.select(database.cashMovementsTable).get(), isEmpty);
      final charge = await database
          .select(database.tabMovementsTable)
          .getSingle();
      expect(
        (charge.type, charge.amount, charge.saleId),
        ('charge', 3200, sale.id),
      );
      final listed = (await dataSource.watchSessionSales().first)!.sales.single;
      expect(listed.customerName, 'Cliente Uno');
      expect(listed.tabPart, 3200);
    });

    test('BR-22: only the tab part of a mixed sale is owed', () async {
      // Act
      await sellOnTab(const [
        SalePayment(method: PaymentMethod.cash, amount: 2000),
        SalePayment(method: PaymentMethod.tab, amount: 1200),
      ]);

      // Assert
      expect(await balanceOf(database), 1200);
      final cash = await database
          .select(database.cashMovementsTable)
          .getSingle();
      expect(cash.amount, 2000);
    });

    test('BR-82: going over the limit does not stop the sale', () async {
      await database.customStatement('UPDATE customers SET credit_limit = 100');
      await sellOnTab(allOnTab);
      expect(await balanceOf(database), 3200);
    });

    test('INV-23, BR-80: with no customer, or one not allowed, nothing is '
        'written', () async {
      // Act / Assert
      await expectLater(
        sellOnTab(allOnTab, customerId: null),
        throwsA(isA<AppError>().having((e) => e.code, 'code', 'INV-23')),
      );
      await database.customStatement('UPDATE customers SET tab_enabled = 0');
      await expectLater(
        sellOnTab(allOnTab),
        throwsA(isA<AppError>().having((e) => e.code, 'code', 'BR-80')),
      );
      expect(await database.select(database.salesTable).get(), isEmpty);
      expect(await stockOf('prod-rum'), 12);
    });

    test('a customer picked for a sale that leaves nothing on the tab is not '
        'written on it', () async {
      await sellOnTab(cash(3200));
      final sale = await database.select(database.salesTable).getSingle();
      expect(sale.customerId, isNull);
    });

    test('a failure halfway leaves no debt', () async {
      // Arrange
      await database.customStatement(
        'CREATE TEMP TRIGGER fail_tab AFTER INSERT ON tab_movements '
        "BEGIN SELECT RAISE(ABORT, 'failed'); END",
      );

      // Act
      await expectLater(sellOnTab(allOnTab), throwsA(isA<AppError>()));

      // Assert
      expect(await balanceOf(database), 0);
      expect(await database.select(database.salesTable).get(), isEmpty);
    });

    test('watchTabCustomers: who may take a tab, with what they owe '
        'now', () async {
      await sellOnTab(allOnTab);
      final customers = await dataSource.watchTabCustomers().first;
      expect(customers.single.balance, 3200);
    });
  });
}
