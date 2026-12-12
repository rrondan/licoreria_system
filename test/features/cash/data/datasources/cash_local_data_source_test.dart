import 'dart:convert';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart' show SqliteException;
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/boleta/boleta.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/datasources/boleta_local_data_source.dart';
import 'package:licoreria_system/core/datasources/cash_session_local_data_source.dart';
import 'package:licoreria_system/core/datasources/tab_local_data_source.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/features/cash/data/datasources/cash_local_data_source.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement_type.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_session.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_session_status.dart';
import 'package:licoreria_system/features/cash/domain/entities/open_cash_session.dart';

import '../../../../support/boleta_fixtures.dart';
import '../../../../support/cash_fixtures.dart';
import '../../../../support/customers_fixtures.dart';
import '../../../../support/fake_clock.dart';
import '../../../../support/sales_fixtures.dart';
import '../../../../support/test_database.dart';

Matcher _refusedWith(String code) =>
    throwsA(isA<AppError>().having((e) => e.code, 'code', code));

/// SQLite's extended result codes, so an invariant test fails if a *different*
/// constraint is what refused the row (PR #6 review, S4).
const int _uniqueViolation = 2067; // SQLITE_CONSTRAINT_UNIQUE
const int _checkViolation = 275; // SQLITE_CONSTRAINT_CHECK

Matcher _violates(int extendedResultCode) => throwsA(
  isA<SqliteException>().having(
    (e) => e.extendedResultCode,
    'extendedResultCode',
    extendedResultCode,
  ),
);

void main() {
  late AppDatabase db;
  late CashLocalDataSource dataSource;
  late FakeClock clock;

  setUp(() async {
    db = openTestDatabase();
    clock = FakeClock();
    final outbox = OutboxWriter(db, clock);
    dataSource = CashLocalDataSource(
      db,
      clock,
      outbox,
      CashSessionLocalDataSource(db, clock, outbox),
      BoletaLocalDataSource(db),
    );
    await insertTestUser(db);
    await insertTestUser(
      db,
      id: 'user-assistant',
      name: 'Luis',
      role: 'assistant',
    );
  });

  tearDown(() => db.close());

  Future<void> open([int openingFloat = 5000]) =>
      dataSource.openSession(openingFloat: openingFloat, userId: 'user-admin');

  Future<void> record(
    CashMovementType type,
    int amount, {
    bool allowOverdraw = false,
    String userId = 'user-admin',
  }) => dataSource.recordMovement(
    type: type,
    amount: amount,
    reason: 'Motivo',
    userId: userId,
    allowOverdraw: allowOverdraw,
  );

  Future<List<SyncOutboxTableData>> outbox() =>
      db.select(db.syncOutboxTable).get();

  test('BR-74: watchHasClosedSession should turn true with the first '
      'close', () async {
    // Arrange
    final seen = <bool>[];
    final subscription = dataSource.watchHasClosedSession().listen(seen.add);
    await open();
    await pumpEventQueue();
    expect(seen.last, isFalse);

    // Act
    await dataSource.closeSession(
      countedAmount: 5000,
      notes: null,
      userId: 'user-admin',
      consolidatedBoleta: null,
    );
    await pumpEventQueue();

    // Assert
    expect(seen.last, isTrue);
    await subscription.cancel();
  });

  test('watchHasClosedSession should not count a deleted close', () async {
    // Arrange
    await open();
    final closed = await dataSource.closeSession(
      countedAmount: 5000,
      notes: null,
      userId: 'user-admin',
      consolidatedBoleta: null,
    );
    expect(await dataSource.watchHasClosedSession().first, isTrue);

    // Act
    await (db.update(db.cashSessionsTable)
          ..where((s) => s.id.equals(closed.id)))
        .write(const CashSessionsTableCompanion(deletedAt: Value(1)));

    // Assert
    expect(await dataSource.watchHasClosedSession().first, isFalse);
  });

  group('openSession — BR-70', () {
    test('should open a session with the float and who opened it', () async {
      // Act
      final session = await dataSource.openSession(
        openingFloat: 5000,
        userId: 'user-assistant',
      );

      // Assert
      expect(session.status, CashSessionStatus.open);
      expect(session.openingFloat, 5000);
      expect(session.openedByUserId, 'user-assistant');
      final rows = await outbox();
      expect(rows.single.entity, 'cash_sessions');
      expect(rows.single.operation, 'insert');
      expect(
        (jsonDecode(rows.single.payload) as Map<String, Object?>)['status'],
        'open',
      );
    });

    test('PR #9 review S2: should stamp the outbox entry with the injected '
        'clock', () async {
      // Act
      await open();

      // Assert
      expect((await outbox()).single.createdAt, morning);
    });

    test('should refuse a second open session', () async {
      // Arrange
      await open();

      // Act / Assert
      expect(open, _refusedWith('BR-70'));
    });

    // Written around the datasource's own check, straight to the table: what
    // refuses it is the partial unique index alone. A valid float, so no
    // other constraint can be what refuses it.
    test('INV-15: rejects opening a session while another is open', () async {
      // Arrange
      await open();

      // Act / Assert
      await expectLater(
        db
            .into(db.cashSessionsTable)
            .insert(
              CashSessionsTableCompanion.insert(
                openedAt: morning,
                openingFloat: 5000,
                status: CashSessionStatus.open,
                openedByUserId: 'user-admin',
                createdAt: morning,
                updatedAt: morning,
              ),
            ),
        _violates(_uniqueViolation),
      );
    });
  });

  group('recordMovement — BR-76, a session from an earlier day', () {
    test('should refuse a movement once the business day has changed, and '
        'write nothing', () async {
      // Arrange — opened at 10:00; the next morning is another business day.
      await open();
      clock.current = DateTime(2026, 12, 11, 9);

      // Act / Assert
      await expectLater(
        () => record(CashMovementType.cashDeposit, 1000),
        _refusedWith('BR-76'),
      );
      expect(await db.select(db.cashMovementsTable).get(), isEmpty);
    });

    test('should still accept a movement after midnight, before the '
        'cutoff', () async {
      // Arrange — 04:59 belongs to the day before (ADR-0030).
      await open();
      clock.current = DateTime(2026, 12, 11, 4, 59);

      // Act
      await record(CashMovementType.cashDeposit, 1000);

      // Assert
      expect(await db.select(db.cashMovementsTable).get(), hasLength(1));
    });

    test('should still let her close it', () async {
      // Arrange
      await open();
      clock.current = DateTime(2026, 12, 11, 9);

      // Act
      final closed = await dataSource.closeSession(
        countedAmount: 5000,
        notes: null,
        userId: 'user-admin',
        consolidatedBoleta: null,
      );

      // Assert
      expect(closed.status, CashSessionStatus.closed);
    });
  });

  group('recordMovement', () {
    test('BR-20: should refuse a movement with no open session', () async {
      expect(
        () => record(CashMovementType.cashDeposit, 1000),
        _refusedWith('BR-20'),
      );
    });

    test('should record a deposit and a withdrawal with their outbox '
        'rows', () async {
      // Arrange
      await open();

      // Act
      await record(CashMovementType.cashDeposit, 1000);
      await record(
        CashMovementType.withdrawal,
        -3000,
        userId: 'user-assistant',
      );

      // Assert
      final movements = await db.select(db.cashMovementsTable).get();
      expect(movements.map((m) => (m.type, m.amount)), [
        (CashMovementType.cashDeposit, 1000),
        (CashMovementType.withdrawal, -3000),
      ]);
      expect(movements.last.userId, 'user-assistant');
      final payloads = (await outbox())
          .where((row) => row.entity == 'cash_movements')
          .map((row) => jsonDecode(row.payload) as Map<String, Object?>)
          .toList();
      expect(payloads.map((p) => p['type']), ['cash_deposit', 'withdrawal']);
    });

    test('BR-77: should refuse a withdrawal larger than the expected cash, '
        'and say how much there should be', () async {
      // Arrange
      await open();

      // Act / Assert
      await expectLater(
        () => record(CashMovementType.withdrawal, -5001),
        throwsA(
          isA<AppError>()
              .having((e) => e.code, 'code', 'BR-77')
              .having((e) => e.message, 'message', contains('S/ 50.00')),
        ),
      );
      expect(await db.select(db.cashMovementsTable).get(), isEmpty);
    });

    test(
      'BR-77: should take exactly the expected cash without asking',
      () async {
        // Arrange
        await open();

        // Act
        await record(CashMovementType.withdrawal, -5000);

        // Assert
        expect(await db.select(db.cashMovementsTable).get(), hasLength(1));
      },
    );

    test('BR-77: should record the larger withdrawal as typed once she '
        'confirms', () async {
      // Arrange
      await open();

      // Act
      await record(CashMovementType.withdrawal, -9000, allowOverdraw: true);

      // Assert
      final movement = await db.select(db.cashMovementsTable).getSingle();
      expect(movement.amount, -9000);
    });

    test('INV-16: rejects a withdrawal without a reason', () async {
      // Arrange
      await open();
      final session = await db.select(db.cashSessionsTable).getSingle();

      // Act / Assert
      await expectLater(
        db
            .into(db.cashMovementsTable)
            .insert(
              CashMovementsTableCompanion.insert(
                cashSessionId: session.id,
                type: CashMovementType.withdrawal,
                amount: -100,
                occurredAt: morning,
                userId: 'user-admin',
                createdAt: morning,
                updatedAt: morning,
              ),
            ),
        _violates(_checkViolation),
      );
    });
  });

  group('closeSession — BR-72', () {
    test('should write expected, counted and the variance as it is', () async {
      // Arrange
      await open();
      await record(CashMovementType.cashDeposit, 1000);
      await record(CashMovementType.withdrawal, -3000);

      // Act
      final closed = await dataSource.closeSession(
        countedAmount: 2950,
        notes: 'Faltó medio sol',
        userId: 'user-assistant',
        consolidatedBoleta: null,
      );

      // Assert — 50.00 + 10.00 − 30.00 = 30.00 expected; 29.50 counted.
      expect(closed.status, CashSessionStatus.closed);
      expect(closed.expectedAmount, 3000);
      expect(closed.countedAmount, 2950);
      expect(closed.variance, -50);
      expect(closed.notes, 'Faltó medio sol');
      expect(closed.closedByUserId, 'user-assistant');
      expect(closed.closedAt, isNotNull);
      final update = (await outbox()).last;
      expect(update.entity, 'cash_sessions');
      expect(update.operation, 'update');
      expect(
        (jsonDecode(update.payload) as Map<String, Object?>)['variance'],
        -50,
      );
    });

    test('should allow the next session to open once closed', () async {
      // Arrange
      await open();
      await dataSource.closeSession(
        countedAmount: 5000,
        notes: null,
        userId: 'user-admin',
        consolidatedBoleta: null,
      );

      // Act
      await open(2000);

      // Assert
      final sessions = await db.select(db.cashSessionsTable).get();
      expect(sessions.map((s) => s.status), [
        CashSessionStatus.closed,
        CashSessionStatus.open,
      ]);
    });

    test('BR-20: should refuse to close when nothing is open', () async {
      expect(
        () => dataSource.closeSession(
          countedAmount: 0,
          notes: null,
          userId: 'user-admin',
          consolidatedBoleta: null,
        ),
        _refusedWith('BR-20'),
      );
    });

    test(
      'INV-17: rejects closing a session without a counted amount',
      () async {
        // Arrange
        await open();

        // Act / Assert — closed, with who and when, but no count.
        await expectLater(
          db
              .update(db.cashSessionsTable)
              .write(
                CashSessionsTableCompanion(
                  status: const Value(CashSessionStatus.closed),
                  closedAt: Value(morning),
                  closedByUserId: const Value('user-admin'),
                  expectedAmount: const Value(5000),
                  variance: const Value(0),
                ),
              ),
          _violates(_checkViolation),
        );
      },
    );
  });

  group('watchOpenSession', () {
    test('should emit null, then the session as it changes, then null once '
        'closed', () async {
      // Arrange
      final emissions = <OpenCashSession?>[];
      final subscription = dataSource.watchOpenSession().listen(emissions.add);
      addTearDown(subscription.cancel);
      await pumpEventQueue();

      // Act
      await open();
      await pumpEventQueue();
      await record(
        CashMovementType.cashDeposit,
        1000,
        userId: 'user-assistant',
      );
      await pumpEventQueue();
      await dataSource.closeSession(
        countedAmount: 6000,
        notes: null,
        userId: 'user-admin',
        consolidatedBoleta: null,
      );
      await pumpEventQueue();

      // Assert
      expect(emissions.first, isNull);
      final withDeposit = emissions.whereType<OpenCashSession>().last;
      expect(withDeposit.expectedAmount, 6000);
      expect(withDeposit.cutoffMinutes, 300);
      expect(withDeposit.nameOf('user-admin'), 'Rosa');
      expect(withDeposit.nameOf('user-assistant'), 'Luis');
      expect(emissions.last, isNull);
    });

    test('UX review: should carry the receipt number of each sale a movement '
        'belongs to', () async {
      // Arrange
      await open();
      final session = await db.select(db.cashSessionsTable).getSingle();
      await db.customStatement(
        'INSERT INTO sales (id, created_at, updated_at, receipt_number, '
        'occurred_at, subtotal, total, user_id, cash_session_id) VALUES '
        "('sale-1', 1, 1, 12, $morning, 3200, 3200, 'user-admin', ?)",
        [session.id],
      );
      await db.customStatement(
        'INSERT INTO sale_payments (id, created_at, updated_at, sale_id, '
        "method, amount) VALUES ('pay-1', 1, 1, 'sale-1', 'cash', 3200)",
      );
      await CashSessionLocalDataSource(
        db,
        clock,
        OutboxWriter(db, clock),
      ).recordSale(
        sessionId: session.id,
        saleId: 'sale-1',
        amount: 3200,
        userId: 'user-admin',
        occurredAt: clock.now().millisecondsSinceEpoch,
      );

      // Act
      final withSale = await dataSource.watchOpenSession().first;

      // Assert
      expect(withSale!.receiptNumbers, {'sale-1': 12});
      expect(withSale.cashSaleCount, 1);
    });

    test('BR-83: should carry the customer of each tab payment', () async {
      // Arrange
      await open();
      final session = await db.select(db.cashSessionsTable).getSingle();
      await insertTestCustomer(db);
      final outbox = OutboxWriter(db, clock);
      final now = clock.now().millisecondsSinceEpoch;
      final paymentId = await TabLocalDataSource(db, clock, outbox)
          .recordPayment(
            customerId: 'customer-1',
            amount: 2000,
            method: PaymentMethod.cash,
            sessionId: session.id,
            userId: 'user-admin',
            occurredAt: now,
          );
      await CashSessionLocalDataSource(db, clock, outbox).recordTabPayment(
        sessionId: session.id,
        tabMovementId: paymentId,
        amount: 2000,
        userId: 'user-admin',
        occurredAt: now,
      );

      // Act
      final withPayment = await dataSource.watchOpenSession().first;

      // Assert
      expect(withPayment!.tabCustomerNames, {paymentId: 'Cliente Uno'});
    });
  });

  group('closeSession: the consolidated Boleta — BR-43', () {
    /// A rum sold at [price], with no Boleta.
    Future<void> sell(int number, int price) async {
      final session = await db.select(db.cashSessionsTable).getSingle();
      await db.customStatement(
        'INSERT INTO sales (id, created_at, updated_at, receipt_number, '
        'cash_session_id, occurred_at, subtotal, discount, total, user_id, '
        "status) VALUES ('sale-$number', 1, 1, $number, '${session.id}', "
        "$morning, $price, 0, $price, 'user-admin', 'completed')",
      );
      await db.customStatement(
        'INSERT INTO sale_lines (id, created_at, updated_at, sale_id, '
        'packaging_id, product_name, packaging_name, factor, '
        'packaging_quantity, base_quantity, unit_price, '
        'applied_chilled_surcharge, base_unit_cost, subtotal, '
        'is_returnable_line, product_id) '
        "VALUES ('line-$number', 1, 1, 'sale-$number', 'pack-rum', 'Ron', "
        "'Botella', 1, 1, 1, $price, 0, 0, $price, 0, 'prod-rum')",
      );
      // INV-10: what was paid is the total. By Yape, so no cash movement is due.
      await db.customStatement(
        'INSERT INTO sale_payments (id, created_at, updated_at, sale_id, '
        "method, amount) VALUES ('pay-$number', 1, 1, 'sale-$number', "
        "'yape', $price)",
      );
    }

    /// The store's own users and the catalog, over a fresh database.
    setUp(() async {
      await db.customStatement('DELETE FROM users');
      await seedSalesCatalog(db);
      await open();
    });

    Future<CashSession> close([Boleta? boleta]) => dataSource.closeSession(
      countedAmount: 5000,
      notes: null,
      userId: 'user-admin',
      consolidatedBoleta: boleta,
    );

    test('should store the paper and the amount of the small sales', () async {
      // Arrange
      await sell(1, 300);
      await sell(2, 500);
      await sell(3, 3200);

      // Act
      final closed = await close(testBoleta);

      // Assert
      expect(closed.consolidatedBoletaSeries, '001');
      expect(closed.consolidatedBoletaNumber, '000046');
      expect(closed.consolidatedBoletaAmount, 800);
    });

    test('should store the amount with no paper, so it shows as still '
        'missing', () async {
      // Arrange
      await sell(1, 300);

      // Act
      final closed = await close();

      // Assert
      expect(closed.consolidatedBoletaNumber, isNull);
      expect(closed.consolidatedBoletaAmount, 300);
    });

    test('should store no amount when no sale called for it', () async {
      // Arrange
      await sell(1, 3200);

      // Act / Assert
      expect((await close()).consolidatedBoletaAmount, isNull);
    });

    test('should store the threshold in force at the close, whether or not '
        'a sale called for a Boleta (S3 of the PR #16 audit)', () async {
      // Arrange
      await db.customStatement(
        "UPDATE parameters SET value = 700 WHERE key = 'document_threshold'",
      );
      await sell(1, 3200);

      // Act
      final closed = await close();

      // Assert
      expect(closed.consolidatedBoletaThreshold, 700);
    });

    test('ADR-0029: should send every column of the closed session to the '
        'outbox', () async {
      // Arrange — a small sale and its Boleta, so the Boleta columns are set,
      // and a close that shares no moment, user or amount with the opening, so
      // a column filled from the wrong field fails too.
      await insertTestUser(
        db,
        id: 'user-assistant',
        name: 'Luis',
        role: 'assistant',
      );
      await sell(1, 300);
      await record(CashMovementType.cashDeposit, 2000);
      clock.current = clock.current.add(const Duration(hours: 1));

      // Act
      await dataSource.closeSession(
        countedAmount: 6900,
        notes: 'Faltó un sol',
        userId: 'user-assistant',
        consolidatedBoleta: testBoleta,
      );

      // Assert — a column left out of the payload fails here.
      final row = await db
          .customSelect('SELECT * FROM cash_sessions')
          .getSingle();
      final payload =
          jsonDecode((await outbox()).last.payload) as Map<String, Object?>;
      expect(payload, {
        for (final MapEntry(:key, :value) in row.data.entries)
          key.replaceAllMapped(
            RegExp('_([a-z])'),
            (match) => match[1]!.toUpperCase(),
          ): value,
      });
      expect(payload['consolidatedBoletaThreshold'], 500);
    });

    test('should refuse a Boleta with nothing to consolidate, and leave the '
        'session open', () async {
      // Arrange
      await sell(1, 3200);

      // Act / Assert
      await expectLater(
        close(testBoleta),
        throwsA(isA<AppError>().having((e) => e.code, 'code', 'BR-43')),
      );
      final row = await db.select(db.cashSessionsTable).getSingle();
      expect(row.status, CashSessionStatus.open);
    });

    test('BR-41: should refuse a paper already recorded on a sale', () async {
      // Arrange
      await sell(1, 300);
      await sell(2, 3200);
      await db.customStatement(
        "UPDATE sales SET issued_document = 'boleta', "
        "document_series = '001', document_number = '000046', "
        "boleta_recorded_at = $morning WHERE id = 'sale-2'",
      );

      // Act / Assert
      await expectLater(
        close(testBoleta),
        throwsA(isA<AppError>().having((e) => e.code, 'code', 'BR-41')),
      );
    });

    test('watchOpenSession should carry the sales with no Boleta', () async {
      // Arrange
      await sell(1, 300);
      await sell(2, 3200);

      // Act
      final session = await dataSource.watchOpenSession().first;

      // Assert
      expect(
        session!.undocumented,
        noUndocumentedSales.copyWith(
          smallCount: 1,
          smallAmount: 300,
          largeCount: 1,
          largeAmount: 3200,
        ),
      );
    });
  });
}
