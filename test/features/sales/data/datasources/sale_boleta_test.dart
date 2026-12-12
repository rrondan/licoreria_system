import 'dart:convert';

import 'package:drift/drift.dart' hide isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/boleta/boleta.dart';
import 'package:licoreria_system/core/boleta/boleta_book.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/datasources/boleta_local_data_source.dart';
import 'package:licoreria_system/core/datasources/cash_session_local_data_source.dart';
import 'package:licoreria_system/core/datasources/inventory_local_data_source.dart';
import 'package:licoreria_system/core/datasources/tab_local_data_source.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/data/datasources/sales_local_data_source.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';

import '../../../../support/boleta_fixtures.dart';
import '../../../../support/fake_clock.dart';
import '../../../../support/sales_fixtures.dart';
import '../../../../support/test_database.dart';

/// The Boleta of a sale, at checkout and from the Ventas tab — BR-41, BR-42.
void main() {
  late AppDatabase db;
  late SalesLocalDataSource dataSource;
  late BoletaLocalDataSource boletas;
  late FakeClock clock;

  setUp(() async {
    db = openTestDatabase();
    clock = FakeClock();
    boletas = BoletaLocalDataSource(db);
    final outbox = OutboxWriter(db, clock);
    dataSource = SalesLocalDataSource(
      db,
      clock,
      outbox,
      InventoryLocalDataSource(db, clock, outbox),
      CashSessionLocalDataSource(db, clock, outbox),
      boletas,
      TabLocalDataSource(db, clock, outbox),
    );
    await seedSalesCatalog(db);
    await openSalesSession(db);
  });

  tearDown(() => db.close());

  Future<String> sell(Cart cart, {Boleta? boleta}) async {
    final recorded = await dataSource.recordSale(
      cart: cart,
      customerId: null,
      payments: [SalePayment(method: PaymentMethod.yape, amount: cart.total)],
      userId: 'user-admin',
      boleta: boleta,
    );
    return recorded.id;
  }

  Future<SalesTableData> row(String id) =>
      (db.select(db.salesTable)..where((s) => s.id.equals(id))).getSingle();

  Future<(String, String?, String?, String?)> document(String id) async {
    final sale = await row(id);
    return (
      sale.issuedDocument,
      sale.documentSeries,
      sale.documentNumber,
      sale.customerIdNumber,
    );
  }

  Matcher refused(String code) =>
      throwsA(isA<AppError>().having((e) => e.code, 'code', code));

  // 22 rums are S/ 704.00.
  final overThreshold = cartOf([(rum(), 22)]);
  const withId = Boleta(
    series: '001',
    number: '000046',
    customerIdNumber: '01234567',
  );

  group('recordSale', () {
    test('BR-41: should store the Boleta with the sale, and read it '
        'back', () async {
      // Act
      final id = await sell(cartOf([(rum(), 1)]), boleta: testBoleta);

      // Assert
      expect(await document(id), ('boleta', '001', '000046', null));
      final listed = await dataSource.watchSessionSales().first;
      expect(listed!.sales.single.boleta, testBoleta);
    });

    test('INV-14: requires the ID number if the total exceeds the threshold '
        'and a Boleta is issued', () async {
      // Act / Assert — and nothing of the sale stays.
      await expectLater(
        sell(overThreshold, boleta: testBoleta),
        refused('INV-14'),
      );
      expect(await db.select(db.salesTable).get(), isEmpty);

      // With the DNI it goes through.
      final id = await sell(overThreshold, boleta: withId);
      expect(await document(id), ('boleta', '001', '000046', '01234567'));
    });

    test('INV-14: does not require the ID number if no Boleta is '
        'issued', () async {
      // Act
      final id = await sell(overThreshold);

      // Assert
      expect(await document(id), ('none', null, null, null));
    });

    test('BR-41: should refuse a paper already recorded, and record '
        'nothing', () async {
      // Arrange
      await sell(cartOf([(rum(), 1)]), boleta: testBoleta);

      // Act / Assert
      await expectLater(
        sell(cartOf([(rum(), 1)]), boleta: testBoleta),
        refused('BR-41'),
      );
      expect(await db.select(db.salesTable).get(), hasLength(1));
    });
  });

  group('the series suggested after a change — BR-41', () {
    // Sale A on the 001 book, then sale B opens the 002 book.
    late String older;
    late String newer;

    setUp(() async {
      older = await sell(
        cartOf([(rum(), 1)]),
        boleta: testBoleta.copyWith(number: '000050'),
      );
      clock.current = clock.current.add(const Duration(minutes: 1));
      newer = await sell(
        cartOf([(rum(), 1)]),
        boleta: testBoleta.copyWith(series: '002', number: '000001'),
      );
      clock.current = clock.current.add(const Duration(minutes: 1));
    });

    Future<(String?, String?)> suggested() async {
      final book = await boletas.book();
      return (book.nextSeries, book.nextNumber);
    }

    test('should stay on the new book when a sale of the old one is '
        'voided', () async {
      await dataSource.voidSale(
        saleId: older,
        reason: 'x',
        userId: 'user-admin',
        mayVoidOthers: true,
        allowOverdraw: false,
      );

      expect(await suggested(), ('002', '000002'));
    });

    test('should stay on the new book when only the DNI of an old sale is '
        'corrected', () async {
      await dataSource.saveBoleta(
        saleId: older,
        boleta: testBoleta.copyWith(
          number: '000050',
          customerIdNumber: '01234567',
        ),
      );

      expect(await suggested(), ('002', '000002'));
    });

    test('should stay on the new book when the number of an old sale is '
        'corrected within its series', () async {
      await dataSource.saveBoleta(
        saleId: older,
        boleta: testBoleta.copyWith(number: '000049'),
      );

      expect(await suggested(), ('002', '000002'));
    });

    test('should follow a sale whose series is corrected', () async {
      await dataSource.saveBoleta(
        saleId: older,
        boleta: testBoleta.copyWith(series: '003', number: '000007'),
      );

      expect(await suggested(), ('003', '000008'));
    });

    test('should follow a Boleta added later to an old sale', () async {
      await dataSource.saveBoleta(saleId: older, boleta: null);
      await dataSource.saveBoleta(
        saleId: older,
        boleta: testBoleta.copyWith(number: '000050'),
      );

      expect(await suggested(), ('001', '000051'));
    });

    test('should go back to the old book when the only Boleta of the new one '
        'is taken off', () async {
      await dataSource.saveBoleta(saleId: newer, boleta: null);

      expect(await suggested(), ('001', '000051'));
    });
  });

  group('saveBoleta', () {
    test('should record, correct and take off the Boleta, each with its '
        'outbox row (ADR-0029)', () async {
      // Arrange
      final id = await sell(cartOf([(rum(), 1)]));
      Future<List<String?>> sent() async => [
        for (final entry
            in await (db.select(db.syncOutboxTable)..where(
                  (o) => o.entityId.equals(id) & o.operation.equals('update'),
                ))
                .get())
          (jsonDecode(entry.payload) as Map<String, dynamic>)['documentNumber']
              as String?,
      ];

      // Act / Assert
      await dataSource.saveBoleta(saleId: id, boleta: testBoleta);
      expect(await document(id), ('boleta', '001', '000046', null));

      await dataSource.saveBoleta(
        saleId: id,
        boleta: testBoleta.copyWith(number: '000047'),
      );
      expect(await document(id), ('boleta', '001', '000047', null));

      await dataSource.saveBoleta(saleId: id, boleta: null);
      expect(await document(id), ('none', null, null, null));
      expect(await sent(), ['000046', '000047', null]);
    });

    test('INV-14: should ask for the DNI here too', () async {
      // Arrange
      final id = await sell(overThreshold);

      // Act / Assert
      await expectLater(
        dataSource.saveBoleta(saleId: id, boleta: testBoleta),
        refused('INV-14'),
      );
      await dataSource.saveBoleta(saleId: id, boleta: withId);
      expect((await row(id)).customerIdNumber, '01234567');
    });

    test('should refuse a voided sale', () async {
      // Arrange
      final id = await sell(cartOf([(rum(), 1)]));
      await dataSource.voidSale(
        saleId: id,
        reason: 'x',
        userId: 'user-admin',
        mayVoidOthers: true,
        allowOverdraw: false,
      );

      // Act / Assert
      await expectLater(
        dataSource.saveBoleta(saleId: id, boleta: testBoleta),
        throwsA(
          isA<AppError>().having(
            (e) => e.message,
            'message',
            SalesStrings.boletaNotOnVoided,
          ),
        ),
      );
    });

    test('should refuse a sale of a closed session: its summary is '
        'printed', () async {
      // Arrange
      final id = await sell(cartOf([(rum(), 1)]));
      await db.customStatement(
        "UPDATE cash_sessions SET status = 'closed', "
        'closed_at = ${clock.current.millisecondsSinceEpoch}, '
        'expected_amount = 5000, counted_amount = 5000, variance = 0, '
        "closed_by_user_id = 'user-admin'",
      );

      // Act / Assert
      await expectLater(
        dataSource.saveBoleta(saleId: id, boleta: testBoleta),
        refused('BR-41'),
      );
      expect((await row(id)).issuedDocument, 'none');
    });

    test('should refuse a sale that is not there', () async {
      await expectLater(
        dataSource.saveBoleta(saleId: 'nope', boleta: testBoleta),
        refused('not-found'),
      );
    });
  });

  test('watchBoletaBook should move on to the next number after a '
      'sale', () async {
    // Arrange
    final seen = <BoletaBook>[];
    final subscription = dataSource.watchBoletaBook().listen(seen.add);
    await pumpEventQueue();
    expect(seen.last.nextNumber, isNull);

    // Act
    await sell(cartOf([(rum(), 1)]), boleta: testBoleta);
    await pumpEventQueue();

    // Assert
    expect(seen.last.nextNumber, '000047');
    await subscription.cancel();
  });
}
