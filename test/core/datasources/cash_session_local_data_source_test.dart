import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/cash/selling_status.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/datasources/cash_session_local_data_source.dart';
import 'package:licoreria_system/core/utils/business_day.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement_type.dart';

import '../../support/cash_fixtures.dart';
import '../../support/fake_clock.dart';
import '../../support/sales_fixtures.dart';
import '../../support/test_database.dart';

void main() {
  late AppDatabase db;
  late FakeClock clock;
  late CashSessionLocalDataSource dataSource;

  setUp(() async {
    db = openTestDatabase();
    clock = FakeClock();
    dataSource = CashSessionLocalDataSource(db, clock, OutboxWriter(db, clock));
    await insertTestUser(db);
  });

  tearDown(() => db.close());

  Future<void> setCutoff(int minutes) => db.customStatement(
    'INSERT INTO store (id, created_at, updated_at, trade_name, ruc, address, '
    "nrus_category, cutoff_hour) VALUES ('store', 1, 1, 'Tienda', "
    "'00000000000', 'Calle', '1', $minutes)",
  );

  /// A sale of S/ 32.00, paid in cash (INV-10).
  Future<void> insertCashSale() async {
    await db.customStatement(
      'INSERT INTO sales (id, created_at, updated_at, receipt_number, '
      'occurred_at, subtotal, total, user_id, cash_session_id) VALUES '
      "('sale-1', 1, 1, 1, $morning, 3200, 3200, 'user-admin', 'session-1')",
    );
    await db.customStatement(
      'INSERT INTO sale_payments (id, created_at, updated_at, sale_id, '
      "method, amount) VALUES ('pay-1', 1, 1, 'sale-1', 'cash', 3200)",
    );
  }

  group('watchSellingStatus', () {
    test('BR-20: should say there is no open session', () async {
      expect(
        await dataSource.watchSellingStatus().first,
        const SellingStatus.noOpenSession(),
      );
    });

    test('should say selling is open with a session of today', () async {
      await openSalesSession(db);
      expect(
        await dataSource.watchSellingStatus().first,
        const SellingStatus.open(),
      );
    });

    test('BR-76: should say the open session is from an earlier day', () async {
      // Arrange
      await openSalesSession(
        db,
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

    test('BR-76: a screen already listening hears the store change its '
        'cutoff', () async {
      // Arrange — opened at 10:00, and it is 04:00 of the next day.
      await openSalesSession(db);
      await setCutoff(5 * 60);
      clock.current = DateTime(2026, 12, 11, 4);
      final seen = <SellingStatus>[];
      final subscription = dataSource.watchSellingStatus().listen(seen.add);
      addTearDown(subscription.cancel);
      await pumpEventQueue();
      expect(seen, [const SellingStatus.open()]);

      // Act — the day now starts at 03:00, so it is already the next one.
      await db
          .update(db.storeTable)
          .write(const StoreTableCompanion(cutoffHour: Value(3 * 60)));
      await pumpEventQueue();

      // Assert
      expect(seen.last, isA<SellingEarlierDaySession>());
    });
  });

  group('openSession', () {
    test('should be null with no session open', () async {
      expect(await dataSource.openSession(), isNull);
    });

    test('should return the open one', () async {
      // Arrange
      await openSalesSession(db);

      // Act
      final session = await dataSource.openSession();

      // Assert
      expect(session?.id, 'session-1');
    });

    test('should ignore a closed one', () async {
      // Arrange
      await openSalesSession(db);
      await db.customStatement(
        "UPDATE cash_sessions SET status = 'closed', "
        'closed_at = ${clock.current.millisecondsSinceEpoch}, '
        'expected_amount = 5000, counted_amount = 5000, variance = 0, '
        "closed_by_user_id = 'user-admin'",
      );

      // Act / Assert
      expect(await dataSource.openSession(), isNull);
    });
  });

  group('cutoffMinutes — ADR-0030', () {
    test('should default to 05:00 before the wizard saved the store', () async {
      expect(
        await dataSource.cutoffMinutes(),
        BusinessDay.defaultCutoffMinutes,
      );
    });

    test("should read the store's own", () async {
      // Arrange
      await setCutoff(360);

      // Act / Assert
      expect(await dataSource.cutoffMinutes(), 360);
    });
  });

  group('isFromEarlierDay — BR-76', () {
    test('should be false for a session opened this business day', () async {
      expect(await dataSource.isFromEarlierDay(buildCashSession()), isFalse);
    });

    test('should be true once the next business day began', () async {
      // Arrange
      clock.current = DateTime(2026, 12, 11, 5);

      // Act / Assert
      expect(await dataSource.isFromEarlierDay(buildCashSession()), isTrue);
    });

    test("should use the store's cutoff, not the default", () async {
      // Arrange: 05:30 is still yesterday when the day starts at 06:00.
      await setCutoff(360);
      clock.current = DateTime(2026, 12, 11, 5, 30);

      // Act / Assert
      expect(await dataSource.isFromEarlierDay(buildCashSession()), isFalse);
    });
  });

  group('recordMovement — ADR-0029', () {
    test('should write the row and an outbox payload carrying every '
        'column', () async {
      // Arrange
      await openSalesSession(db);

      // Act
      final movement = await dataSource.recordMovement(
        sessionId: 'session-1',
        type: CashMovementType.withdrawal,
        amount: -1500,
        userId: 'user-admin',
        occurredAt: morning,
        reason: 'Hielo',
      );

      // Assert
      final row = await db.select(db.cashMovementsTable).getSingle();
      expect(row, movement);
      final outbox = await db.select(db.syncOutboxTable).getSingle();
      expect(outbox.entity, 'cash_movements');
      expect(outbox.entityId, movement.id);
      expect(jsonDecode(outbox.payload), {
        'id': row.id,
        'cashSessionId': 'session-1',
        'type': 'withdrawal',
        'amount': -1500,
        'saleId': null,
        'reason': 'Hielo',
        'occurredAt': morning,
        'userId': 'user-admin',
        'tabMovementId': null,
        'createdAt': morning,
        'updatedAt': morning,
        'deletedAt': null,
      });
    });
  });

  group('recordSale — BR-71', () {
    test('should write a sale movement linked to its sale', () async {
      // Arrange
      await openSalesSession(db);
      await insertCashSale();

      // Act
      await dataSource.recordSale(
        sessionId: 'session-1',
        saleId: 'sale-1',
        amount: 3200,
        userId: 'user-admin',
        occurredAt: morning,
      );

      // Assert
      final row = await db.select(db.cashMovementsTable).getSingle();
      expect(row.type, CashMovementType.sale);
      expect(row.saleId, 'sale-1');
      expect(row.amount, 3200);
    });
  });

  group('recordExternalWithdrawal — BR-63', () {
    test('INV-16: should write the cash in, positive, with its reason and '
        'its outbox row, linked to no sale and no tab payment', () async {
      // Arrange
      await openSalesSession(db);
      final occurredAt = tenAm
          .subtract(const Duration(minutes: 5))
          .millisecondsSinceEpoch;

      // Act
      await dataSource.recordExternalWithdrawal(
        sessionId: 'session-1',
        amount: 1250,
        reason: 'Para la fiesta del vecino',
        userId: 'user-admin',
        occurredAt: occurredAt,
      );

      // Assert
      final row = await db.select(db.cashMovementsTable).getSingle();
      expect(row.cashSessionId, 'session-1');
      expect(row.type, CashMovementType.externalWithdrawal);
      expect(row.amount, 1250);
      expect(row.reason, 'Para la fiesta del vecino');
      expect(row.userId, 'user-admin');
      expect(row.occurredAt, occurredAt);
      expect(row.saleId, isNull);
      expect(row.tabMovementId, isNull);
      final outbox = await db.select(db.syncOutboxTable).getSingle();
      expect(outbox.entity, 'cash_movements');
      expect(outbox.entityId, row.id);
      expect(outbox.operation, 'insert');
      expect(jsonDecode(outbox.payload), {
        'id': row.id,
        'cashSessionId': 'session-1',
        'type': 'external_withdrawal',
        'amount': 1250,
        'saleId': null,
        'reason': 'Para la fiesta del vecino',
        'occurredAt': occurredAt,
        'userId': 'user-admin',
        'tabMovementId': null,
        'createdAt': morning,
        'updatedAt': morning,
        'deletedAt': null,
      });
      // The drawer holds it (BR-71): the float and what was paid.
      final session = (await dataSource.openSession())!;
      expect(await dataSource.expectedCash(session), 5000 + 1250);
    });
  });

  group('expectedCash — BR-71', () {
    test('should be the opening float plus every movement', () async {
      // Arrange
      await openSalesSession(db);
      final session = (await dataSource.openSession())!;
      await dataSource.recordMovement(
        sessionId: 'session-1',
        type: CashMovementType.withdrawal,
        amount: -1500,
        userId: 'user-admin',
        occurredAt: morning,
        reason: 'Hielo',
      );
      await dataSource.recordMovement(
        sessionId: 'session-1',
        type: CashMovementType.cashDeposit,
        amount: 2000,
        userId: 'user-admin',
        occurredAt: morning,
        reason: 'Sencillo',
      );

      // Act / Assert
      expect(await dataSource.expectedCash(session), 5000 - 1500 + 2000);
    });

    test('BR-77: expectedCashIfShort names the expected cash only when it is '
        'short (PR #11 review, 8)', () async {
      // Arrange: S/ 50.00 in the drawer.
      await openSalesSession(db);
      final session = (await dataSource.openSession())!;

      // Act / Assert
      expect(await dataSource.expectedCashIfShort(session, 5001), 5000);
      expect(await dataSource.expectedCashIfShort(session, 5000), isNull);
      expect(await dataSource.expectedCashIfShort(session, 0), isNull);
    });
  });

  group('recordVoid — BR-24', () {
    test('should write the cash part out, negative, with the reason and '
        'the sale', () async {
      // Arrange
      await openSalesSession(db);
      await insertCashSale();
      await dataSource.recordSale(
        sessionId: 'session-1',
        saleId: 'sale-1',
        amount: 3200,
        userId: 'user-admin',
        occurredAt: morning,
      );

      // The store marks the sale first (INV-13).
      await db.customStatement(
        "UPDATE sales SET status = 'voided', void_reason = 'Error de cobro', "
        "voided_at = $morning, voided_by_user_id = 'user-admin'",
      );

      // Act
      await dataSource.recordVoid(
        sessionId: 'session-1',
        saleId: 'sale-1',
        amount: 3200,
        reason: 'Error de cobro',
        userId: 'user-admin',
        occurredAt: morning,
      );

      // Assert
      final row = (await db.select(db.cashMovementsTable).get()).singleWhere(
        (movement) => movement.type == CashMovementType.voidSale,
      );
      expect(row.amount, -3200);
      expect(row.reason, 'Error de cobro');
      expect(row.saleId, 'sale-1');
      // The drawer is back to its float: what went out had come in (BR-71).
      final session = (await dataSource.openSession())!;
      expect(await dataSource.expectedCash(session), 5000);
    });
  });
}
