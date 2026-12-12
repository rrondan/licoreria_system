import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/datasources/boleta_local_data_source.dart';
import 'package:licoreria_system/core/error/app_error.dart';

import '../../support/boleta_fixtures.dart';
import '../../support/cash_fixtures.dart';
import '../../support/sales_fixtures.dart';
import '../../support/test_database.dart';

void main() {
  late AppDatabase db;
  late BoletaLocalDataSource dataSource;

  setUp(() async {
    db = openTestDatabase();
    dataSource = BoletaLocalDataSource(db);
    await seedSalesCatalog(db);
    await openSalesSession(db);
  });

  tearDown(() => db.close());

  /// A sale of rum, with the deposits of some bottles when [deposit] is set.
  Future<void> sale(
    int number, {
    int merchandise = 0,
    int deposit = 0,
    int discount = 0,
    String session = 'session-1',
    bool voided = false,
    (String, String)? boleta,
  }) async {
    final status = voided
        ? "'voided', 'x', $morning, 'user-admin'"
        : "'completed', NULL, NULL, NULL";
    final document = boleta == null
        ? "'none', NULL, NULL"
        : "'boleta', '${boleta.$1}', '${boleta.$2}'";
    await db.customStatement(
      'INSERT INTO sales (id, created_at, updated_at, receipt_number, '
      'cash_session_id, occurred_at, subtotal, discount, total, user_id, '
      'status, void_reason, voided_at, voided_by_user_id, issued_document, '
      'document_series, document_number, boleta_recorded_at) VALUES '
      "('sale-$number', 1, "
      '${morning + number}, '
      "$number, '$session', ${morning + number}, ${merchandise + deposit}, "
      "$discount, ${merchandise + deposit - discount}, 'user-admin', "
      '$status, $document, ${boleta == null ? 'NULL' : morning + number})',
    );
    // INV-10: what was paid is the total. By Yape, so no cash movement is due.
    await db.customStatement(
      'INSERT INTO sale_payments (id, created_at, updated_at, sale_id, '
      "method, amount) VALUES ('pay-$number', 1, 1, 'sale-$number', 'yape', "
      '${merchandise + deposit - discount})',
    );
    for (final (id, product, pack, name, amount, returnable) in [
      ('rum', 'prod-rum', 'pack-rum', 'Ron', merchandise, 0),
      ('dep', 'prod-bottle', 'pack-bottle', 'Botella', deposit, 1),
    ]) {
      if (amount == 0) continue;
      await db.customStatement(
        'INSERT INTO sale_lines (id, created_at, updated_at, sale_id, '
        'packaging_id, product_name, packaging_name, factor, '
        'packaging_quantity, base_quantity, unit_price, '
        'applied_chilled_surcharge, base_unit_cost, subtotal, '
        'is_returnable_line, product_id) '
        "VALUES ('$id-$number', 1, 1, 'sale-$number', '$pack', '$name', "
        "'Unidad', 1, 1, 1, $amount, 0, 0, $amount, $returnable, '$product')",
      );
    }
  }

  Future<void> closedSession(String id, {String? number}) => db.customStatement(
    'INSERT INTO cash_sessions (id, created_at, updated_at, opened_at, '
    'opening_float, closed_at, expected_amount, counted_amount, variance, '
    'status, opened_by_user_id, closed_by_user_id, '
    'consolidated_boleta_series, consolidated_boleta_number, '
    "consolidated_boleta_amount) VALUES ('$id', 1, 1, 1, 5000, "
    "${morning + 100}, 5000, 5000, 0, 'closed', 'user-admin', 'user-admin', "
    "${number == null ? 'NULL, NULL' : "'001', '$number'"}, 300)",
  );

  group('book', () {
    test('should read the thresholds the schema seeds, with nothing to '
        'suggest before the first Boleta (BR-42, BR-43)', () async {
      expect(
        await dataSource.book(),
        testBoletaBook.copyWith(nextSeries: null, nextNumber: null),
      );
    });

    test('should follow a threshold that changed: it is a parameter, not '
        'code', () async {
      // Arrange
      await db.customStatement(
        "UPDATE parameters SET value = 800 WHERE key = 'document_threshold'",
      );

      // Act / Assert
      expect((await dataSource.book()).documentThreshold, 800);
    });

    test('should suggest the number after the highest of the series last '
        'used', () async {
      // Arrange — the 001 book is the older one; on 002, a number was
      // recorded out of order.
      await sale(1, merchandise: 3200, boleta: ('001', '000900'));
      await sale(2, merchandise: 3200, boleta: ('002', '000012'));
      await sale(3, merchandise: 3200, boleta: ('002', '000009'));

      // Act
      final book = await dataSource.book();

      // Assert
      expect((book.nextSeries, book.nextNumber), ('002', '000013'));
    });

    test('should suggest the series of the Boleta recorded last, not of the '
        'sale that happened last (S2 of the PR #16 audit)', () async {
      // Arrange — the 001 book is on the later sale; the 002 Boleta was added
      // afterwards to the earlier one.
      await sale(1, merchandise: 3200);
      await sale(2, merchandise: 3200, boleta: ('001', '000010'));
      await db.customStatement(
        "UPDATE sales SET issued_document = 'boleta', document_series = '002', "
        "document_number = '000005', boleta_recorded_at = ${morning + 1000} "
        "WHERE id = 'sale-1'",
      );

      // Act
      final book = await dataSource.book();

      // Assert
      expect((book.nextSeries, book.nextNumber), ('002', '000006'));
    });

    test('should count the consolidated Boleta of a close, and the paper of '
        'a voided sale', () async {
      // Arrange
      await sale(1, merchandise: 3200, voided: true, boleta: ('001', '000050'));
      expect((await dataSource.book()).nextNumber, '000051');
      await closedSession('session-0', number: '000051');

      // Act / Assert
      expect((await dataSource.book()).nextNumber, '000052');
    });
  });

  group('undocumentedSales — BR-43', () {
    test('should split what was sold at S/ 5.00, deposits left out', () async {
      // Arrange
      await sale(1, merchandise: 450, deposit: 1200);
      await sale(2, merchandise: 500);
      await sale(3, merchandise: 700, discount: 200);
      await sale(4, merchandise: 501);

      // Act
      final sales = await dataSource.undocumentedSales('session-1');

      // Assert
      expect(
        sales,
        noUndocumentedSales.copyWith(
          smallCount: 3,
          smallAmount: 1450,
          largeCount: 1,
          largeAmount: 501,
        ),
      );
    });

    test('should leave out what has its Boleta, what was voided, deposits '
        'sold alone, and other sessions', () async {
      // Arrange
      await closedSession('session-0');
      await sale(1, merchandise: 300, boleta: ('001', '000001'));
      await sale(2, merchandise: 300, voided: true);
      await sale(3, deposit: 1000);
      await sale(4, merchandise: 300, session: 'session-0');

      // Act / Assert
      expect(
        await dataSource.undocumentedSales('session-1'),
        noUndocumentedSales,
      );
    });
  });

  group('requireUsable — BR-41', () {
    Matcher refused(String code, String message) => throwsA(
      isA<AppError>()
          .having((e) => e.code, 'code', code)
          .having((e) => e.message, 'message', message),
    );

    test('should refuse a paper already recorded on a sale, even a voided '
        'one, and name the sale', () async {
      // Arrange
      await sale(7, merchandise: 3200, voided: true, boleta: ('001', '000046'));

      // Act / Assert
      await expectLater(
        dataSource.requireUsable(testBoleta, context: 'test'),
        refused(
          'BR-41',
          'La boleta 001-000046 ya está anotada en la venta N° 7.',
        ),
      );
      await dataSource.requireUsable(
        testBoleta.copyWith(series: '002'),
        context: 'test',
      );
    });

    test('should refuse the paper of an earlier close', () async {
      // Arrange
      await closedSession('session-0', number: '000046');

      // Act / Assert
      for (final except in [null, 'sale-1']) {
        await expectLater(
          dataSource.requireUsable(
            testBoleta,
            context: 'test',
            exceptSaleId: except,
          ),
          refused(
            'BR-41',
            'La boleta 001-000046 ya está anotada en un cierre de caja.',
          ),
        );
      }
    });

    test('should let a sale keep its own paper when it is corrected', () async {
      // Arrange
      await sale(7, merchandise: 3200, boleta: ('001', '000046'));

      // Act / Assert
      await dataSource.requireUsable(
        testBoleta.copyWith(customerIdNumber: '01234567'),
        context: 'test',
        exceptSaleId: 'sale-7',
      );
    });

    test('should refuse a field that is not valid, whoever sent it', () async {
      await expectLater(
        dataSource.requireUsable(
          testBoleta.copyWith(customerIdNumber: '123'),
          context: 'test',
        ),
        throwsA(isA<ValidationError>()),
      );
    });
  });
}
