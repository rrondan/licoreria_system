import 'package:drift/drift.dart' hide isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/features/printing/data/datasources/print_queue_local_data_source.dart';
import 'package:licoreria_system/features/printing/data/renderers/esc_pos_receipt_renderer.dart';
import 'package:licoreria_system/features/printing/domain/entities/print_job.dart';
import 'package:licoreria_system/features/printing/domain/entities/print_job_status.dart';
import 'package:licoreria_system/features/printing/domain/entities/print_job_type.dart';
import 'package:licoreria_system/features/printing/domain/entities/receipt.dart';

import '../../../../support/cash_fixtures.dart';
import '../../../../support/fake_clock.dart';
import '../../../../support/printing_fixtures.dart';
import '../../../../support/sales_fixtures.dart';
import '../../../../support/test_database.dart';

/// `print_queue`, and the receipt read from a sale's snapshots — against a
/// real in-memory database.
void main() {
  late AppDatabase db;
  late PrintQueueLocalDataSource dataSource;

  setUp(() async {
    db = openTestDatabase();
    dataSource = PrintQueueLocalDataSource(db, FakeClock());
    await seedSalesCatalog(db);
    await openSalesSession(db);
  });

  tearDown(() => db.close());

  /// Sale 7: two chilled Pilsen bottles with their deposits and a rum, paid
  /// in cash and Yape, recorded at [occurredAt].
  Future<void> insertSale({
    int? occurredAt,
    String document = "'none', NULL, NULL",
  }) async {
    final at = occurredAt ?? morning;
    for (final sql in [
      'INSERT INTO sales (id, created_at, updated_at, receipt_number, '
          'cash_session_id, occurred_at, subtotal, discount, total, '
          'issued_document, document_series, document_number, user_id) VALUES '
          "('sale-7', $at, $at, 7, 'session-1', $at, 4300, 0, 4300, "
          "$document, 'user-admin')",
      'INSERT INTO sale_lines (id, created_at, updated_at, sale_id, '
          'product_id, packaging_id, product_name, packaging_name, factor, '
          'packaging_quantity, base_quantity, unit_price, is_chilled, '
          'applied_chilled_surcharge, subtotal, base_unit_cost, '
          'is_returnable_line) VALUES '
          "('l1', 1, 1, 'sale-7', 'prod-pilsen', 'pack-pilsen-unit', "
          "'Cerveza Pilsen 650ml retornable', 'Botella', 1, 2, 2, 450, 1, 50, "
          '1000, 310, 0), '
          "('l2', 1, 1, 'sale-7', 'prod-rum', 'pack-rum', "
          "'Ron Cartavio 750ml', 'Botella', 1, 1, 1, 3200, 0, 0, 3200, 2400, "
          '0), '
          "('l3', 1, 1, 'sale-7', 'prod-bottle', 'pack-bottle', "
          "'Botella 650ml retornable', 'Unidad', 1, 2, 2, 50, 0, 0, 100, 40, "
          '1)',
      'INSERT INTO sale_payments (id, created_at, updated_at, sale_id, '
          'method, amount) VALUES '
          "('p1', 1, 1, 'sale-7', 'cash', 3000), "
          "('p2', 1, 1, 'sale-7', 'yape', 1300)",
    ]) {
      await db.customStatement(sql);
    }
  }

  Future<void> insertStore({int cutoff = 300}) => db.customStatement(
    'INSERT INTO store (id, created_at, updated_at, trade_name, ruc, address, '
    "nrus_category, receipt_footer, cutoff_hour) VALUES ('store', 1, 1, "
    "'Licoreria Demo', '00000000000', 'Calle Falsa 123', '1', 'Gracias', "
    '$cutoff)',
  );

  /// The void's own write, as the sales feature's transaction leaves it.
  Future<void> voidSale() =>
      (db.update(db.salesTable)..where((s) => s.id.equals('sale-7'))).write(
        SalesTableCompanion(
          status: const Value('voided'),
          voidedAt: Value(morning),
          voidReason: const Value('Se equivoco'),
          voidedByUserId: const Value('user-admin'),
        ),
      );

  group('readReceipt', () {
    test('should read the sale as sold: lines, deposits apart, payments and '
        'totals', () async {
      // Arrange
      await insertSale();
      await insertStore();

      // Act
      final receipt = await dataSource.readReceipt(
        saleId: 'sale-7',
        change: 200,
        reprint: false,
      );

      // Assert
      expect(
        receipt,
        Receipt(
          store: const ReceiptStore(
            tradeName: 'Licoreria Demo',
            ruc: '00000000000',
            address: 'Calle Falsa 123',
            phone: null,
            footer: 'Gracias',
          ),
          receiptNumber: 7,
          occurredAt: morning,
          businessDay: null,
          customerName: null,
          lines: const [
            ReceiptLine(
              quantity: 2,
              description: 'Cerveza Pilsen 650ml retornable Botella',
              amount: 900,
              chilledSurcharge: 100,
            ),
            ReceiptLine(
              quantity: 1,
              description: 'Ron Cartavio 750ml Botella',
              amount: 3200,
              chilledSurcharge: 0,
            ),
          ],
          deposits: const [
            ReceiptLine(
              quantity: 2,
              description: 'Botella 650ml retornable Unidad',
              amount: 100,
              chilledSurcharge: 0,
            ),
          ],
          subtotal: 4300,
          discount: 0,
          total: 4300,
          payments: const [
            ReceiptPayment(method: PaymentMethod.cash, amount: 3000),
            ReceiptPayment(method: PaymentMethod.yape, amount: 1300),
          ],
          boleta: null,
          change: 200,
          isReprint: false,
          opensCashDrawer: true,
        ),
      );
    });

    test('BR-100: should print the names and prices sold, whatever the '
        'catalog says now', () async {
      // Arrange
      await insertSale();
      await db.customStatement(
        "UPDATE products SET name = 'Renombrado', deleted_at = 2",
      );
      await db.customStatement(
        "UPDATE packagings SET name = 'Otra', price = 99900, "
        'chilled_surcharge = 900 WHERE price IS NOT NULL '
        'AND chilled_surcharge IS NOT NULL',
      );

      // Act
      final receipt = await dataSource.readReceipt(
        saleId: 'sale-7',
        change: null,
        reprint: true,
      );

      // Assert
      expect(
        receipt.lines.first,
        const ReceiptLine(
          quantity: 2,
          description: 'Cerveza Pilsen 650ml retornable Botella',
          amount: 900,
          chilledSurcharge: 100,
        ),
      );
      expect(receipt.lines, hasLength(2));
      expect(receipt.deposits, hasLength(1));
    });

    test('should read the discount the sale had', () async {
      // Arrange
      await insertSale();
      await db.customStatement('UPDATE sales SET discount = 300, total = 4000');

      // Act
      final receipt = await dataSource.readReceipt(
        saleId: 'sale-7',
        change: null,
        reprint: true,
      );

      // Assert
      expect(receipt.subtotal, 4300);
      expect(receipt.discount, 300);
      expect(receipt.total, 4000);
    });

    test('a voided sale should be refused, saying which', () async {
      // Arrange
      await insertSale();
      await voidSale();

      // Act & Assert
      await expectLater(
        () => dataSource.readReceipt(
          saleId: 'sale-7',
          change: null,
          reprint: true,
        ),
        throwsA(
          isA<BusinessError>()
              .having((e) => e.code, 'code', 'voided')
              .having((e) => e.message, 'message', contains('N° 7')),
        ),
      );
    });

    test('BR-94: a reprint never opens the drawer', () async {
      // Arrange
      await insertSale();

      // Act
      final receipt = await dataSource.readReceipt(
        saleId: 'sale-7',
        change: null,
        reprint: true,
      );

      // Assert
      expect(receipt.opensCashDrawer, isFalse);
      expect(receipt.isReprint, isTrue);
      expect(receipt.store, isNull);
    });

    test('BR-94: a sale with no cash does not open the drawer', () async {
      // Arrange
      await insertSale();
      await db.customStatement(
        "UPDATE sale_payments SET method = 'card' WHERE id = 'p1'",
      );

      // Act
      final receipt = await dataSource.readReceipt(
        saleId: 'sale-7',
        change: 0,
        reprint: false,
      );

      // Assert
      expect(receipt.opensCashDrawer, isFalse);
    });

    test('ADR-0030: a sale after midnight carries the business day it '
        'belongs to', () async {
      // Arrange: 00:30 on the 11th belongs to the 10th.
      await insertSale(
        occurredAt: DateTime(2026, 12, 11, 0, 30).millisecondsSinceEpoch,
      );

      // Act
      final receipt = await dataSource.readReceipt(
        saleId: 'sale-7',
        change: 0,
        reprint: false,
      );

      // Assert
      expect(receipt.businessDay, DateTime(2026, 12, 10));
    });

    test("ADR-0030: the store's own cutoff hour decides the business "
        'day', () async {
      // Arrange: the day starts at 01:00, so 02:00 is already the 11th...
      await insertStore(cutoff: 60);
      await insertSale(
        occurredAt: DateTime(2026, 12, 11, 2).millisecondsSinceEpoch,
      );

      // Act
      final receipt = await dataSource.readReceipt(
        saleId: 'sale-7',
        change: 0,
        reprint: false,
      );

      // Assert: ...which the default cutoff, 05:00, would call the 10th.
      expect(receipt.businessDay, isNull);
    });

    test('BR-41: should read the Boleta filled in for the sale', () async {
      // Arrange
      await insertSale(document: "'boleta', 'B001', '000045'");

      // Act
      final receipt = await dataSource.readReceipt(
        saleId: 'sale-7',
        change: 0,
        reprint: false,
      );

      // Assert
      expect(receipt.boleta, 'B001-000045');
    });

    test("BR-42: the customer's DNI should never reach the ticket "
        '(decided 2026-12-11)', () async {
      // Arrange
      await insertSale(document: "'boleta', 'B001', '000045'");
      await db.customStatement(
        "UPDATE sales SET customer_id_number = '01234567'",
      );

      // Act
      final receipt = await dataSource.readReceipt(
        saleId: 'sale-7',
        change: 0,
        reprint: false,
      );

      // Assert
      expect(receipt.toString(), contains('000045'));
      expect(receipt.toString(), isNot(contains('01234567')));
    });

    test('should refuse a sale that does not exist', () {
      expect(
        () => dataSource.readReceipt(saleId: 'nope', change: 0, reprint: false),
        throwsA(isA<BusinessError>()),
      );
    });
  });

  group('the queue', () {
    Future<void> enqueue([List<int> bytes = const [1, 2, 3]]) => dataSource
        .insert(type: PrintJobType.saleReceipt, saleId: 'sale-7', bytes: bytes);

    setUp(insertSale);

    test('should queue a print pending, with its bytes, and list it with '
        'its receipt number', () async {
      // Act
      await enqueue();

      // Assert
      final next = await dataSource.nextPending();
      expect(next?.bytes, [1, 2, 3]);
      expect(next?.attempts, 0);
      final jobs = await dataSource.watchUnprinted().first;
      expect(jobs.single.receiptNumber, 7);
      expect(jobs.single.status, PrintJobStatus.pending);
      expect(jobs.single.type, PrintJobType.saleReceipt);
    });

    test('should take the oldest pending first', () async {
      // Arrange
      await enqueue([1]);
      await enqueue([2]);

      // Act & Assert
      expect((await dataSource.nextPending())?.bytes, [1]);
    });

    test('a printed print leaves the list, and is purged', () async {
      // Arrange
      await enqueue();
      final id = (await dataSource.nextPending())!.id;

      // Act
      await dataSource.markPrinted(id);

      // Assert
      expect(await dataSource.watchUnprinted().first, isEmpty);
      expect(await dataSource.nextPending(), isNull);
      await dataSource.tidyAtStart();
      expect(await db.select(db.printQueueTable).get(), isEmpty);
    });

    test('BR-94: only the first attempt opens the drawer — a retry prints '
        'without the pulse', () async {
      // Arrange
      const renderer = EscPosReceiptRenderer();
      await enqueue(renderer.render(buildReceipt()));
      final first = (await dataSource.nextPending())!;

      // Act
      await dataSource.markAttemptFailed(first.id, 'Sin papel');

      // Assert
      expect(first.bytes, renderer.render(buildReceipt()));
      expect(
        (await dataSource.nextPending())?.bytes,
        renderer.render(buildReceipt(opensCashDrawer: false)),
      );
    });

    test('BR-94: a ticket still waiting when the app closed prints without '
        'the pulse, though it was never tried', () async {
      // Arrange
      const renderer = EscPosReceiptRenderer();
      await enqueue(renderer.render(buildReceipt()));

      // Act
      await dataSource.tidyAtStart();

      // Assert
      final next = await dataSource.nextPending();
      expect(next?.attempts, 0);
      expect(
        next?.bytes,
        renderer.render(buildReceipt(opensCashDrawer: false)),
      );
    });

    test("a voided sale's ticket leaves the queue at once (decided "
        '2026-12-11)', () async {
      // Arrange
      await enqueue();
      expect(await dataSource.watchUnprinted().first, hasLength(1));

      // Act
      await voidSale();

      // Assert
      expect(await dataSource.nextPending(), isNull);
      expect(await dataSource.watchUnprinted().first, isEmpty);
      await dataSource.tidyAtStart();
      expect(await db.select(db.printQueueTable).get(), isEmpty);
    });

    test("a voided sale's failed ticket leaves the bar too", () async {
      // Arrange
      await enqueue();
      final id = (await dataSource.nextPending())!.id;
      for (var i = 0; i < PrintJob.maxAutomaticAttempts; i++) {
        await dataSource.markAttemptFailed(id, 'Sin papel');
      }
      final lists = dataSource.watchUnprinted().map((jobs) => jobs.length);
      final seen = expectLater(lists, emitsInOrder([1, 0]));
      await pumpEventQueue();

      // Act: the stream hears the sale change, not only the queue.
      await (db.update(
        db.salesTable,
      )..where((s) => s.id.equals('sale-7'))).write(
        SalesTableCompanion(
          status: const Value('voided'),
          voidedAt: Value(morning),
          voidReason: const Value('Se equivocó'),
          voidedByUserId: const Value('user-admin'),
        ),
      );

      // Assert
      await seen;
    });

    test('a print of no sale stays in the queue', () async {
      // Arrange
      await dataSource.insert(
        type: PrintJobType.sessionClose,
        saleId: null,
        bytes: const [1],
      );

      // Act
      await dataSource.tidyAtStart();

      // Assert
      expect((await dataSource.nextPending())?.bytes, [1]);
      expect(await dataSource.watchUnprinted().first, hasLength(1));
    });

    test(
      'should count failed attempts, and turn failed at the third',
      () async {
        // Arrange
        await enqueue();
        final id = (await dataSource.nextPending())!.id;

        // Act
        for (var i = 0; i < PrintJob.maxAutomaticAttempts - 1; i++) {
          await dataSource.markAttemptFailed(id, 'Sin papel');
        }
        final retrying = (await dataSource.watchUnprinted().first).single;
        await dataSource.markAttemptFailed(id, 'Sin papel');
        final failed = (await dataSource.watchUnprinted().first).single;

        // Assert
        expect(retrying.status, PrintJobStatus.pending);
        expect(retrying.attempts, 2);
        expect(failed.status, PrintJobStatus.failed);
        expect(failed.lastError, 'Sin papel');
        expect(await dataSource.nextPending(), isNull);
      },
    );

    test(
      'retryFailed should put the failed back in the queue from zero',
      () async {
        // Arrange
        await enqueue();
        final id = (await dataSource.nextPending())!.id;
        for (var i = 0; i < PrintJob.maxAutomaticAttempts; i++) {
          await dataSource.markAttemptFailed(id, 'Sin papel');
        }

        // Act
        await dataSource.retryFailed();

        // Assert
        final next = await dataSource.nextPending();
        expect(next?.id, id);
        expect(next?.attempts, 0);
      },
    );

    test('discard should take a print out for good', () async {
      // Arrange
      await enqueue();
      final id = (await dataSource.nextPending())!.id;

      // Act
      await dataSource.discard(id);

      // Assert
      expect(await dataSource.watchUnprinted().first, isEmpty);
    });

    test('the type CHECK should hold', () async {
      expect(
        () => db.customStatement(
          'INSERT INTO print_queue (type, payload, created_at) '
          "VALUES ('invoice', x'00', 1)",
        ),
        throwsA(anything),
      );
    });
  });
}
