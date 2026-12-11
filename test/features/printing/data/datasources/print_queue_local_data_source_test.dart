import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/printing/data/datasources/print_queue_local_data_source.dart';
import 'package:licoreria_system/features/printing/domain/entities/print_job.dart';
import 'package:licoreria_system/features/printing/domain/entities/print_job_status.dart';
import 'package:licoreria_system/features/printing/domain/entities/print_job_type.dart';
import 'package:licoreria_system/features/printing/domain/entities/receipt.dart';

import '../../../../support/cash_fixtures.dart';
import '../../../../support/fake_clock.dart';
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

  Future<void> insertStore() => db.customStatement(
    'INSERT INTO store (id, created_at, updated_at, trade_name, ruc, address, '
    "nrus_category, receipt_footer) VALUES ('store', 1, 1, 'Licoreria Demo', "
    "'00000000000', 'Calle Falsa 123', '1', 'Gracias')",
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
            ReceiptPayment(method: 'cash', amount: 3000),
            ReceiptPayment(method: 'yape', amount: 1300),
          ],
          boleta: null,
          change: 200,
          isReprint: false,
          opensCashDrawer: true,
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
      await dataSource.purgePrinted();
      expect(await db.select(db.printQueueTable).get(), isEmpty);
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
