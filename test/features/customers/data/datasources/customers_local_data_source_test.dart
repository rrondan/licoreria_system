import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/datasources/cash_session_local_data_source.dart';
import 'package:licoreria_system/core/datasources/tab_local_data_source.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement_type.dart';
import 'package:licoreria_system/features/customers/constants/customers_strings.dart';
import 'package:licoreria_system/features/customers/data/datasources/customers_local_data_source.dart';

import '../../../../support/cash_fixtures.dart';
import '../../../../support/customers_fixtures.dart';
import '../../../../support/fake_clock.dart';
import '../../../../support/sales_fixtures.dart';
import '../../../../support/test_database.dart';

/// Customers, tab payments, prior debts and their voids — BR-80 to BR-84 —
/// against a real in-memory database.
void main() {
  late AppDatabase db;
  late FakeClock clock;
  late CustomersLocalDataSource dataSource;
  late TabLocalDataSource tab;

  setUp(() async {
    db = openTestDatabase();
    clock = FakeClock();
    final outbox = OutboxWriter(db, clock);
    tab = TabLocalDataSource(db, clock, outbox);
    dataSource = CustomersLocalDataSource(
      db,
      clock,
      tab,
      CashSessionLocalDataSource(db, clock, outbox),
    );
    await seedSalesCatalog(db);
    await insertTestUser(
      db,
      id: 'user-assistant',
      name: 'Luis',
      role: 'assistant',
    );
    await insertTestCustomer(db);
  });

  tearDown(() => db.close());

  Matcher refusedWith(String code, [String? message]) => throwsA(
    isA<AppError>()
        .having((e) => e.code, 'code', code)
        .having(
          (e) => e.message,
          'message',
          message == null ? anything : equals(message),
        ),
  );

  Future<void> owe(int amount) => dataSource.recordPriorDebt(
    customerId: 'customer-1',
    amount: amount,
    notes: 'Cuaderno',
    userId: 'user-admin',
  );

  Future<void> pay(
    int amount, {
    PaymentMethod method = PaymentMethod.cash,
    String userId = 'user-admin',
  }) => dataSource.recordPayment(
    customerId: 'customer-1',
    amount: amount,
    method: method,
    userId: userId,
  );

  Future<String> lastMovementId() async =>
      (await dataSource.watchTab('customer-1').first).first.id;

  Future<void> voidIt(
    String id, {
    String reason = 'Me equivoqué',
    String userId = 'user-admin',
    bool mayVoidOthers = true,
    bool mayManageCustomers = true,
    bool allowOverdraw = false,
  }) => dataSource.voidMovement(
    movementId: id,
    reason: reason,
    userId: userId,
    mayVoidOthers: mayVoidOthers,
    mayManageCustomers: mayManageCustomers,
    allowOverdraw: allowOverdraw,
  );

  Future<List<(CashMovementType, int)>> cashMoves() async => [
    for (final m in await db.select(db.cashMovementsTable).get())
      (m.type, m.amount),
  ];

  Future<void> closeSession() => db.customStatement(
    "UPDATE cash_sessions SET status = 'closed', closed_at = $morning, "
    'expected_amount = 0, counted_amount = 0, variance = 0, '
    "closed_by_user_id = 'user-admin' WHERE status = 'open'",
  );

  group('saveCustomer', () {
    test('BR-80: registers a customer owing nothing, with its outbox '
        'row', () async {
      // Act
      final saved = await dataSource.saveCustomer(
        id: null,
        name: 'Cliente Dos',
        phone: '900 000 000',
        tabEnabled: true,
        creditLimit: 10000,
        notes: null,
      );

      // Assert
      expect(saved.tabBalance, 0);
      final customers = await dataSource.watchCustomers().first;
      expect(customers.map((c) => c.name), ['Cliente Dos', 'Cliente Uno']);
      expect(customers.first, saved);
      final outbox = await db.select(db.syncOutboxTable).getSingle();
      expect(
        (outbox.entity, outbox.operation, outbox.entityId),
        ('customers', 'insert', saved.id),
      );
    });

    test('editing keeps the balance, and clears what she emptied', () async {
      // Arrange
      await owe(4500);

      // Act
      final saved = await dataSource.saveCustomer(
        id: 'customer-1',
        name: 'Cliente Uno B',
        phone: null,
        tabEnabled: false,
        creditLimit: 0,
        notes: null,
      );

      // Assert
      expect(saved.name, 'Cliente Uno B');
      expect(saved.tabEnabled, isFalse);
      expect(saved.tabBalance, 4500);
    });

    test('a customer that does not exist is refused', () async {
      await expectLater(
        dataSource.saveCustomer(
          id: 'nobody',
          name: 'X',
          phone: null,
          tabEnabled: true,
          creditLimit: 0,
          notes: null,
        ),
        refusedWith('not-found'),
      );
    });
  });

  group('recordPriorDebt', () {
    test('BR-84: is owed, says where it comes from, and moves no cash and '
        'needs no session', () async {
      // Act
      await owe(4500);

      // Assert
      expect(await balanceOf(db), 4500);
      final movement = (await dataSource.watchTab('customer-1').first).single;
      expect(movement.isPriorDebt, isTrue);
      expect(movement.notes, 'Cuaderno');
      expect(movement.userName, 'Rosa');
      expect(await cashMoves(), isEmpty);
    });

    test('BR-80: is refused to a customer not allowed a tab', () async {
      // Arrange
      await insertTestCustomer(db, id: 'customer-3', tabEnabled: false);

      // Act / Assert
      await expectLater(
        () => dataSource.recordPriorDebt(
          customerId: 'customer-3',
          amount: 4500,
          notes: 'Cuaderno',
          userId: 'user-admin',
        ),
        refusedWith('BR-80'),
      );
      expect(await dataSource.watchTab('customer-3').first, isEmpty);
    });
  });

  group('recordPayment', () {
    test('BR-81, BR-83: in cash it lowers the debt and enters the '
        'drawer', () async {
      // Arrange
      await openSalesSession(db);
      await owe(4500);

      // Act
      await pay(2000, userId: 'user-assistant');

      // Assert
      expect(await balanceOf(db), 2500);
      final movement = (await dataSource.watchTab('customer-1').first).first;
      expect(movement.isPayment, isTrue);
      expect(movement.method, PaymentMethod.cash);
      expect(movement.userName, 'Luis');
      expect(movement.isOfOpenSession, isTrue);
      final cash = await db.select(db.cashMovementsTable).getSingle();
      expect(cash.type, CashMovementType.tabPayment);
      expect(cash.amount, 2000);
      expect(cash.tabMovementId, movement.id);
      expect(cash.userId, 'user-assistant');
    });

    test('BR-71: by Yape it lowers the debt and the drawer stays', () async {
      // Arrange
      await openSalesSession(db);
      await owe(4500);

      // Act
      await pay(4500, method: PaymentMethod.yape);

      // Assert
      expect(await balanceOf(db), 0);
      expect(await cashMoves(), isEmpty);
    });

    test('BR-83: more than they owe is refused, and nothing is '
        'written', () async {
      // Arrange
      await openSalesSession(db);
      await owe(4500);

      // Act / Assert
      await expectLater(
        pay(4501),
        refusedWith('BR-83', 'Solo debe S/ 45.00: no se puede cobrar más.'),
      );
      expect(await balanceOf(db), 4500);
      expect(await cashMoves(), isEmpty);
    });

    test('BR-83: someone who owes nothing pays nothing', () async {
      await openSalesSession(db);
      await expectLater(
        pay(100),
        refusedWith('BR-83', '${CustomersStrings.owesNothing}.'),
      );
    });

    test('BR-20: with no session open it is refused', () async {
      await owe(4500);
      await expectLater(
        pay(100),
        refusedWith('BR-20', CustomersStrings.noOpenSession),
      );
    });

    test('BR-76: in a session of an earlier business day it is '
        'refused', () async {
      await openSalesSession(db);
      await owe(4500);
      clock.current = DateTime(2026, 12, 11, 9);
      await expectLater(
        pay(100),
        refusedWith('BR-76', CustomersStrings.earlierDaySession),
      );
    });

    test('BR-80: one who may not take a tab any more can still pay', () async {
      // Arrange
      await openSalesSession(db);
      await owe(4500);
      await db.customStatement('UPDATE customers SET tab_enabled = 0');

      // Act
      await pay(4500);

      // Assert
      expect(await balanceOf(db), 0);
    });
  });

  group('voidMovement', () {
    test('BR-83: a cash payment is owed again and leaves the drawer', () async {
      // Arrange
      await openSalesSession(db);
      await owe(4500);
      await pay(2000);
      final id = await lastMovementId();

      // Act
      await voidIt(id);

      // Assert
      expect(await balanceOf(db), 4500);
      expect(await cashMoves(), [
        (CashMovementType.tabPayment, 2000),
        (CashMovementType.voidSale, -2000),
      ]);
      final movement = (await dataSource.watchTab('customer-1').first).first;
      expect(movement.isVoided, isTrue);
      expect(movement.voidReason, 'Me equivoqué');
      expect(movement.voidedByName, 'Rosa');
    });

    test('a payment by Yape moves no cash when voided', () async {
      await openSalesSession(db);
      await owe(4500);
      await pay(2000, method: PaymentMethod.yape);
      await voidIt(await lastMovementId());
      expect(await balanceOf(db), 4500);
      expect(await cashMoves(), isEmpty);
    });

    test('BR-83: twice is refused', () async {
      await openSalesSession(db);
      await owe(4500);
      await pay(2000);
      final id = await lastMovementId();
      await voidIt(id);
      await expectLater(
        voidIt(id),
        refusedWith('BR-83', CustomersStrings.alreadyVoided),
      );
      expect(await balanceOf(db), 4500);
    });

    test('BR-110: the assistant voids only what they took', () async {
      // Arrange
      await openSalesSession(db);
      await owe(4500);
      await pay(1000);
      final hers = await lastMovementId();
      clock.current = clock.current.add(const Duration(minutes: 1));
      await pay(500, userId: 'user-assistant');
      final own = await lastMovementId();

      // Act / Assert
      await expectLater(
        voidIt(
          hers,
          userId: 'user-assistant',
          mayVoidOthers: false,
          mayManageCustomers: false,
        ),
        refusedWith('BR-110', CustomersStrings.cannotVoidOthers),
      );
      await voidIt(
        own,
        userId: 'user-assistant',
        mayVoidOthers: false,
        mayManageCustomers: false,
      );
      expect(await balanceOf(db), 3500);
    });

    test('BR-83: a payment of a closed session is refused', () async {
      // Arrange
      await openSalesSession(db);
      await owe(4500);
      await pay(2000);
      final id = await lastMovementId();
      await closeSession();

      // Act / Assert — with none open, then with another one open.
      await expectLater(voidIt(id), refusedWith('BR-20'));
      await db.customStatement(
        'INSERT INTO cash_sessions (id, created_at, updated_at, opened_at, '
        "opening_float, status, opened_by_user_id) VALUES ('session-2', 3, 3, "
        "$morning, 5000, 'open', 'user-admin')",
      );
      await expectLater(voidIt(id), refusedWith('BR-83'));
      // Written with SQL, which the streams do not hear.
      db.markTablesUpdated({db.cashSessionsTable});
      final movement = (await dataSource.watchTab('customer-1').first).first;
      expect(movement.isOfOpenSession, isFalse);
    });

    test('BR-76: a session of an earlier business day is refused', () async {
      await openSalesSession(db);
      await owe(4500);
      await pay(2000);
      final id = await lastMovementId();
      clock.current = DateTime(2026, 12, 11, 9);
      await expectLater(voidIt(id), refusedWith('BR-76'));
    });

    test('BR-76: the history says which payments wait for the close of an '
        'earlier day', () async {
      // Arrange
      await openSalesSession(db);
      await owe(4500);
      await pay(2000);
      Future<List<bool>> waiting() async => [
        for (final m in await dataSource.watchTab('customer-1').first)
          m.isOfEarlierDaySession,
      ];

      // Act / Assert — the payment first, then the earlier debt, of no session.
      expect(await waiting(), [false, false]);
      clock.current = DateTime(2026, 12, 11, 9);
      db.markTablesUpdated({db.cashSessionsTable});
      expect(await waiting(), [true, false]);
      await closeSession();
      db.markTablesUpdated({db.cashSessionsTable});
      expect(await waiting(), [false, false]);
    });

    test('BR-77: more cash than the drawer should hold is asked '
        'first', () async {
      // Arrange — S/ 50.00 + 20.00 paid − 60.00 taken out = S/ 10.00.
      await openSalesSession(db);
      await owe(4500);
      await pay(2000);
      final id = await lastMovementId();
      await db.customStatement(
        'INSERT INTO cash_movements (id, created_at, updated_at, '
        'cash_session_id, type, amount, reason, occurred_at, user_id) VALUES '
        "('w-1', 1, 1, 'session-1', 'withdrawal', -6000, 'Proveedor', 1, "
        "'user-admin')",
      );

      // Act / Assert
      await expectLater(
        voidIt(id),
        refusedWith(
          'BR-77',
          'Según el sistema hay S/ 10.00 en caja. ¿Devolver S/ 20.00 igual? '
              'La diferencia saldrá en el arqueo.',
        ),
      );
      await voidIt(id, allowOverdraw: true);
      expect(await balanceOf(db), 4500);
    });

    test('BR-84: a prior debt is voided at any time, only by the '
        'administrator', () async {
      // Arrange — no session was ever open.
      await owe(4500);
      final id = await lastMovementId();

      // Act / Assert
      await expectLater(
        voidIt(id, mayManageCustomers: false),
        refusedWith('BR-113'),
      );
      await voidIt(id);
      expect(await balanceOf(db), 0);
      final movement = (await dataSource.watchTab('customer-1').first).single;
      expect(movement.isVoided, isTrue);
    });

    test('BR-83, BR-84: with a blank reason nothing is voided', () async {
      // Arrange
      await openSalesSession(db);
      await owe(4500);
      final debt = await lastMovementId();
      await pay(2000);
      final payment = await lastMovementId();

      // Act / Assert
      for (final id in [debt, payment]) {
        await expectLater(
          voidIt(id, reason: '   '),
          refusedWith('BR-83', CustomersStrings.reasonRequired),
        );
      }
      expect(await balanceOf(db), 2500);
    });

    test('BR-24: a sale\'s charge goes with its sale', () async {
      // Arrange
      await openSalesSession(db);
      await db.customStatement(
        'INSERT INTO sales (id, created_at, updated_at, receipt_number, '
        'cash_session_id, customer_id, occurred_at, subtotal, total, user_id) '
        "VALUES ('sale-1', 1, 1, 1, 'session-1', 'customer-1', $morning, "
        "3200, 3200, 'user-admin')",
      );
      await db.customStatement(
        'INSERT INTO sale_lines (id, created_at, updated_at, sale_id, '
        'product_id, packaging_id, product_name, packaging_name, factor, '
        'packaging_quantity, base_quantity, unit_price, subtotal, '
        'base_unit_cost, is_returnable_line) VALUES '
        "('line-1', 1, 1, 'sale-1', 'prod-rum', 'pack-rum', "
        "'Ron Cartavio 750ml', 'Botella', 1, 1, 1, 3200, 3200, 2400, 0)",
      );
      await db.customStatement(
        'INSERT INTO sale_payments (id, created_at, updated_at, sale_id, '
        "method, amount) VALUES ('payment-1', 1, 1, 'sale-1', 'tab', 3200)",
      );
      await tab.recordCharge(
        customerId: 'customer-1',
        amount: 3200,
        saleId: 'sale-1',
        userId: 'user-admin',
        occurredAt: morning,
      );

      // Act / Assert
      await expectLater(
        voidIt(await lastMovementId()),
        refusedWith('BR-24', CustomersStrings.voidTheSale),
      );
      expect(await balanceOf(db), 3200);
    });

    test('one that does not exist is refused', () async {
      await expectLater(voidIt('nothing'), refusedWith('not-found'));
    });
  });

  test('watchCustomers: by name, an accent or Ñ in its place, and two of the '
      'same name in a fixed order', () async {
    // Arrange
    for (final (id, name) in [
      ('c-2', 'Zoila'),
      ('c-6', 'ángela'),
      ('c-4', 'Ñato'),
      ('c-5', 'Ángela'),
    ]) {
      await insertTestCustomer(db, id: id, name: name);
    }

    // Act
    final customers = await dataSource.watchCustomers().first;

    // Assert
    expect(customers.map((c) => (c.id, c.name)), [
      ('c-5', 'Ángela'),
      ('c-6', 'ángela'),
      ('customer-1', 'Cliente Uno'),
      ('c-4', 'Ñato'),
      ('c-2', 'Zoila'),
    ]);
  });

  test('watchTab: newest first, and it follows the writes', () async {
    // Arrange
    await openSalesSession(db);
    await owe(4500);
    final seen = dataSource
        .watchTab('customer-1')
        .map((tab) => tab.map((m) => m.amount).toList());

    // Act / Assert
    final expectation = expectLater(
      seen,
      emitsInOrder([
        [4500],
        [1000, 4500],
      ]),
    );
    await pumpEventQueue();
    await pay(1000);
    await expectation;
  });
}
