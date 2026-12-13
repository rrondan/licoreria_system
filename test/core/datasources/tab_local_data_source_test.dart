import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/constants/tab_strings.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/datasources/tab_local_data_source.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';

import '../../support/cash_fixtures.dart';
import '../../support/customers_fixtures.dart';
import '../../support/fake_clock.dart';
import '../../support/sales_fixtures.dart';
import '../../support/test_database.dart';

/// The one writer of tab movements and of the balance — INV-22.
void main() {
  late AppDatabase db;
  late TabLocalDataSource tab;

  setUp(() async {
    db = openTestDatabase();
    final clock = FakeClock();
    tab = TabLocalDataSource(db, clock, OutboxWriter(db, clock));
    await insertTestUser(db);
    await openSalesSession(db);
    await insertTestCustomer(db);
  });

  tearDown(() => db.close());

  Future<void> charge(int amount, {String customerId = 'customer-1'}) =>
      tab.recordCharge(
        customerId: customerId,
        amount: amount,
        userId: 'user-admin',
        occurredAt: morning,
        notes: 'Cuaderno',
      );

  Future<String> pay(int amount) => tab.recordPayment(
    customerId: 'customer-1',
    amount: amount,
    method: PaymentMethod.yape,
    sessionId: 'session-1',
    userId: 'user-admin',
    occurredAt: morning,
  );

  Matcher refusedWith(String code, String message) => throwsA(
    isA<AppError>()
        .having((e) => e.code, 'code', code)
        .having((e) => e.message, 'message', message),
  );

  test('INV-22: after 20 charges and payments, tab_balance '
      'reconciles', () async {
    // Arrange
    await insertTestCustomer(db, id: 'customer-2', name: 'Cliente Dos');
    await charge(700, customerId: 'customer-2');

    // Act — ten charges and ten payments, one of each voided.
    var expected = 0;
    late String lastPayment;
    for (var i = 1; i <= 10; i++) {
      await charge(i * 1000);
      lastPayment = await pay(i * 350);
      expected += i * 1000 - i * 350;
      expect(await balanceOf(db), expected);
    }
    await tab.voidMovement(
      lastPayment,
      reason: 'Error',
      userId: 'user-admin',
      occurredAt: morning,
    );
    final firstCharge = await (db.select(
      db.tabMovementsTable,
    )..where((m) => m.amount.equals(1000))).getSingle();
    await tab.voidMovement(
      firstCharge.id,
      reason: 'Error',
      userId: 'user-admin',
      occurredAt: morning,
    );

    // Assert — and the other customer's is untouched.
    expect(await balanceOf(db), expected + 3500 - 1000);
    expect(await balanceOf(db, 'customer-2'), 700);
  });

  test('BR-83: a void stays in the history with who, when and why', () async {
    // Arrange
    await charge(2000);
    final id = await pay(500);

    // Act
    await tab.voidMovement(
      id,
      reason: 'Era otro cliente',
      userId: 'user-admin',
      occurredAt: morning + 5,
    );

    // Assert
    final row = await (db.select(
      db.tabMovementsTable,
    )..where((m) => m.id.equals(id))).getSingle();
    expect(row.deletedAt, isNull);
    expect(row.voidedAt, morning + 5);
    expect(row.voidReason, 'Era otro cliente');
    expect(row.voidedByUserId, 'user-admin');
  });

  test('ADR-0029: each write leaves the movement and the customer in the '
      'outbox', () async {
    // Act
    await charge(2000);
    final id = await pay(500);

    // Assert
    final rows = await db.select(db.syncOutboxTable).get();
    expect(rows.map((r) => (r.entity, r.operation)), [
      ('tab_movements', 'insert'),
      ('customers', 'update'),
      ('tab_movements', 'insert'),
      ('customers', 'update'),
    ]);
    final payment = jsonDecode(rows[2].payload) as Map<String, Object?>;
    expect(payment['id'], id);
    expect(payment['method'], 'yape');
    expect(payment['cashSessionId'], 'session-1');
    final customer = jsonDecode(rows[3].payload) as Map<String, Object?>;
    expect(customer['tabBalance'], 1500);
  });

  test('BR-80: only who may take a tab is offered, by name', () async {
    // Arrange
    await insertTestCustomer(db, id: 'c-2', name: 'ana');
    await insertTestCustomer(db, id: 'c-3', name: 'Beto', tabEnabled: false);
    await charge(2000);

    // Act
    final customers = await tab.tabCustomers();

    // Assert
    expect(customers.map((c) => (c.name, c.balance)), [
      ('ana', 0),
      ('Cliente Uno', 2000),
    ]);
  });

  test('a name that starts with an accent or Ñ goes in its place, not after '
      'Z', () async {
    // Arrange
    for (final (id, name) in [
      ('c-2', 'Zoila'),
      ('c-3', 'Ñato'),
      ('c-4', 'Ángela'),
    ]) {
      await insertTestCustomer(db, id: id, name: name);
    }

    // Act / Assert
    expect((await tab.tabCustomers()).map((c) => c.name), [
      'Ángela',
      'Cliente Uno',
      'Ñato',
      'Zoila',
    ]);
  });

  test('INV-23, BR-80: a charge needs a customer who may take it', () async {
    // Arrange
    await insertTestCustomer(db, id: 'c-3', name: 'Beto', tabEnabled: false);

    // Act / Assert
    await expectLater(
      tab.requireTabAllowed(null, context: 'test'),
      refusedWith('INV-23', TabStrings.customerRequired),
    );
    for (final id in ['c-3', 'nobody']) {
      await expectLater(
        tab.requireTabAllowed(id, context: 'test'),
        refusedWith('BR-80', TabStrings.tabNotAllowed),
      );
    }
    await tab.requireTabAllowed('customer-1', context: 'test');
  });
}
