import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/datasources/boleta_local_data_source.dart';
import 'package:licoreria_system/core/datasources/cash_session_local_data_source.dart';
import 'package:licoreria_system/core/datasources/tab_local_data_source.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/features/printing/constants/printing_strings.dart';
import 'package:licoreria_system/features/printing/data/datasources/closing_summary_local_data_source.dart';
import 'package:licoreria_system/features/printing/domain/entities/closing_summary.dart';
import 'package:licoreria_system/features/printing/domain/entities/receipt.dart';

import '../../../../support/cash_fixtures.dart';
import '../../../../support/customers_fixtures.dart';
import '../../../../support/fake_clock.dart';
import '../../../../support/sales_fixtures.dart';
import '../../../../support/test_database.dart';

/// BR-74 read from rows. A whole day through the real use cases is
/// `test/core/printing/closing_summary_printing_test.dart`; here are the rows
/// that day cannot write yet.
void main() {
  late AppDatabase db;
  late ClosingSummaryLocalDataSource dataSource;
  late TabLocalDataSource tab;
  late CashSessionLocalDataSource sessions;

  setUp(() async {
    db = openTestDatabase();
    final clock = FakeClock();
    final outbox = OutboxWriter(db, clock);
    tab = TabLocalDataSource(db, clock, outbox);
    sessions = CashSessionLocalDataSource(db, clock, outbox);
    dataSource = ClosingSummaryLocalDataSource(db, BoletaLocalDataSource(db));
    await seedSalesCatalog(db);
    await insertTestUser(
      db,
      id: 'user-assistant',
      name: 'Luis',
      role: 'assistant',
    );
  });

  tearDown(() => db.close());

  Future<void> closedSession(
    String id, {
    required int openedAt,
    required int closedAt,
    int expected = 5000,
    int counted = 5000,
  }) => db.customStatement(
    'INSERT INTO cash_sessions (id, created_at, updated_at, opened_at, '
    'opening_float, closed_at, expected_amount, counted_amount, variance, '
    'status, opened_by_user_id, closed_by_user_id) VALUES '
    "('$id', 1, 1, $openedAt, 5000, $closedAt, $expected, $counted, "
    "${counted - expected}, 'closed', 'user-admin', 'user-assistant')",
  );

  Future<void> movement(
    String id,
    String session,
    String type,
    int amount, {
    String? reason,
  }) => db.customStatement(
    'INSERT INTO cash_movements (id, created_at, updated_at, '
    'cash_session_id, type, amount, reason, occurred_at, user_id) VALUES '
    "('$id', 1, 1, '$session', '$type', $amount, "
    "${reason == null ? 'NULL' : "'$reason'"}, $morning, 'user-admin')",
  );

  /// What 'customer-1' paid of their tab in 'session-1', through the app's own
  /// writers: it lowers the balance (INV-22), and its cash is in the drawer,
  /// taken back out when it was [voided].
  Future<void> paidTab(
    PaymentMethod method,
    int amount, {
    bool voided = false,
  }) async {
    final id = await tab.recordPayment(
      customerId: 'customer-1',
      amount: amount,
      method: method,
      sessionId: 'session-1',
      userId: 'user-admin',
      occurredAt: morning,
    );
    final isCash = method == PaymentMethod.cash;
    if (isCash) {
      await sessions.recordTabPayment(
        sessionId: 'session-1',
        tabMovementId: id,
        amount: amount,
        userId: 'user-admin',
        occurredAt: morning,
      );
    }
    if (!voided) return;
    await tab.voidMovement(
      id,
      reason: 'Error',
      userId: 'user-admin',
      occurredAt: morning,
    );
    if (isCash) {
      await sessions.recordTabPaymentVoid(
        sessionId: 'session-1',
        tabMovementId: id,
        amount: amount,
        reason: 'Error',
        userId: 'user-admin',
        occurredAt: morning,
      );
    }
  }

  /// A sale as the database stores it: the payments are its total (INV-10), and
  /// its cash is in the drawer, taken back out by the void. What goes on the
  /// tab is charged to [customerId] (INV-22, INV-23).
  Future<void> sale(
    int number, {
    required int merchandise,
    int deposit = 0,
    int discount = 0,
    required Map<String, int> payments,
    bool voided = false,
    String? customerId,
  }) async {
    final subtotal = merchandise + deposit;
    final total = subtotal - discount;
    expect(payments.values.fold<int>(0, (sum, a) => sum + a), total);
    await db.customStatement(
      'INSERT INTO sales (id, created_at, updated_at, receipt_number, '
      'cash_session_id, customer_id, occurred_at, subtotal, discount, total, '
      'user_id, status, void_reason, voided_at, voided_by_user_id) VALUES '
      "('sale-$number', 1, 1, $number, 'session-1', "
      "${customerId == null ? 'NULL' : "'$customerId'"}, $morning, $subtotal, "
      "$discount, $total, 'user-admin', "
      "${voided ? "'voided', 'Error', $morning, 'user-admin'" : "'completed', NULL, NULL, NULL"})",
    );
    Future<void> line(
      String id,
      String product,
      String packaging,
      int amount,
      int returnable,
    ) => db.customStatement(
      'INSERT INTO sale_lines (id, created_at, updated_at, sale_id, '
      'product_id, packaging_id, product_name, packaging_name, factor, '
      'packaging_quantity, base_quantity, unit_price, subtotal, '
      'base_unit_cost, is_returnable_line) VALUES '
      "('$id-$number', 1, 1, 'sale-$number', '$product', '$packaging', 'x', "
      "'x', 1, 1, 1, $amount, $amount, 0, $returnable)",
    );
    await line('m', 'prod-rum', 'pack-rum', merchandise, 0);
    if (deposit > 0) {
      await line('d', 'prod-bottle', 'pack-bottle', deposit, 1);
    }
    for (final MapEntry(:key, :value) in payments.entries) {
      await db.customStatement(
        'INSERT INTO sale_payments (id, created_at, updated_at, sale_id, '
        "method, amount) VALUES ('p-$key-$number', 1, 1, 'sale-$number', "
        "'$key', $value)",
      );
    }
    if (payments['tab'] case final onTab?) {
      await tab.recordCharge(
        customerId: customerId!,
        amount: onTab,
        saleId: 'sale-$number',
        userId: 'user-admin',
        occurredAt: morning,
      );
    }
    for (final (type, amount) in [
      if (payments['cash'] case final cash?) ...[
        ('sale', cash),
        if (voided) ('void', -cash),
      ],
    ]) {
      await db.customStatement(
        'INSERT INTO cash_movements (id, created_at, updated_at, '
        'cash_session_id, type, amount, sale_id, reason, occurred_at, '
        "user_id) VALUES ('$type-$number', 1, 1, 'session-1', '$type', "
        "$amount, 'sale-$number', ${type == 'void' ? "'Error'" : 'NULL'}, "
        "$morning, 'user-admin')",
      );
    }
  }

  const hour = 3600 * 1000;

  test('BR-102, BR-103: should add up completed sales only, with their '
      'discount, deposits and mixed payments', () async {
    // Arrange
    // The float and the cash of the two completed sales.
    await closedSession(
      'session-1',
      openedAt: morning,
      closedAt: morning + hour,
      expected: 5000 + 2000 + 600,
      counted: 5000 + 2000 + 600,
    );
    await sale(
      1,
      merchandise: 3200,
      deposit: 50,
      discount: 250,
      payments: {'cash': 2000, 'yape': 1000},
    );
    await sale(2, merchandise: 1000, payments: {'cash': 600, 'card': 400});
    await sale(
      3,
      merchandise: 9000,
      deposit: 100,
      discount: 500,
      payments: {'cash': 8600},
      voided: true,
    );

    // Act
    final summary = await dataSource.read(
      sessionId: 'session-1',
      reprint: false,
    );

    // Assert
    expect(summary.completedSales, 2);
    expect(summary.voidedSales, 1);
    expect(summary.merchandise, 4200);
    expect(summary.deposits, 50);
    expect(summary.discounts, 250);
    expect(summary.payments, const [
      ReceiptPayment(method: PaymentMethod.cash, amount: 2600),
      ReceiptPayment(method: PaymentMethod.yape, amount: 1000),
      ReceiptPayment(method: PaymentMethod.plin, amount: 0),
      ReceiptPayment(method: PaymentMethod.card, amount: 400),
      ReceiptPayment(method: PaymentMethod.tab, amount: 0),
    ]);
    expect(
      summary.totalSold,
      summary.merchandise + summary.deposits - summary.discounts,
    );
    expect(summary.cashSales, 2000 + 600 + 8600);
    expect(summary.voids, -8600);
    expect(summary.expectedAmount, 7600);
    expect(
      summary.openingFloat + summary.cashSales + summary.voids,
      summary.expectedAmount,
    );
  });

  test('should read a close with no sales as zeros, every method '
      'listed', () async {
    // Arrange
    await closedSession(
      'session-1',
      openedAt: morning,
      closedAt: morning + hour,
      counted: 4800,
    );

    // Act
    final summary = await dataSource.read(
      sessionId: 'session-1',
      reprint: false,
    );

    // Assert
    expect(summary.openedBy, 'Rosa');
    expect(summary.closedBy, 'Luis');
    expect(summary.businessDay, DateTime(2026, 12, 10));
    expect(summary.completedSales, 0);
    expect(summary.voidedSales, 0);
    expect(summary.totalSold, 0);
    expect(summary.payments, [
      for (final method in PaymentMethod.offered)
        ReceiptPayment(method: method, amount: 0),
    ]);
    expect(summary.tabPayments, isEmpty);
    expect(summary.variance, -200);
    expect(summary.isReprint, isFalse);
  });

  test('ADR-0030: a session opened at 00:30 belongs to the day '
      'before', () async {
    // Arrange
    final halfPastMidnight = DateTime(
      2026,
      12,
      11,
      0,
      30,
    ).millisecondsSinceEpoch;
    await closedSession(
      'session-1',
      openedAt: halfPastMidnight,
      closedAt: halfPastMidnight + hour,
    );

    // Act
    final summary = await dataSource.read(sessionId: null, reprint: true);

    // Assert
    expect(summary.businessDay, DateTime(2026, 12, 10));
    expect(summary.isReprint, isTrue);
  });

  test('should keep each movement in its line, so it adds up', () async {
    // Arrange
    await closedSession(
      'session-1',
      openedAt: morning,
      closedAt: morning + hour,
      expected: 5000 + 2000 - 1000 - 500 - 300 + 700,
    );
    await movement('m1', 'session-1', 'cash_deposit', 2000, reason: 'Sencillo');
    await movement('m2', 'session-1', 'withdrawal', -1000, reason: 'Hielo');
    await movement('m3', 'session-1', 'withdrawal', -500, reason: 'Pasaje');
    await movement('m4', 'session-1', 'returnable_refund', -300);
    await insertTestCustomer(db);
    await tab.recordCharge(
      customerId: 'customer-1',
      amount: 700,
      notes: 'Cuaderno',
      userId: 'user-admin',
      occurredAt: morning,
    );
    await paidTab(PaymentMethod.cash, 700);

    // Act
    final summary = await dataSource.read(
      sessionId: 'session-1',
      reprint: false,
    );

    // Assert
    expect(summary.cashDeposits, const [
      ClosingMovement(reason: 'Sencillo', amount: 2000),
    ]);
    expect(summary.withdrawals, const [
      ClosingMovement(reason: 'Hielo', amount: -1000),
      ClosingMovement(reason: 'Pasaje', amount: -500),
    ]);
    expect(summary.returnableRefunds, -300);
    expect(summary.cashTabPayments, 700);
    expect(summary.otherMovements, 0);
    expect(summary.expectedAmount, 5900);
  });

  test('BR-74: should read the external withdrawals with their reasons, in '
      'order, and not as other movements', () async {
    // Arrange
    await closedSession(
      'session-1',
      openedAt: morning,
      closedAt: morning + hour,
      expected: 5000 + 2000 + 1250 + 4000 - 1000,
    );
    await movement('m1', 'session-1', 'cash_deposit', 2000, reason: 'Sencillo');
    for (final (amount, reason) in [(1250, 'Vecina'), (4000, 'Evento')]) {
      await sessions.recordExternalWithdrawal(
        sessionId: 'session-1',
        amount: amount,
        reason: reason,
        userId: 'user-admin',
        occurredAt: morning,
      );
    }
    await movement('m2', 'session-1', 'withdrawal', -1000, reason: 'Hielo');

    // Act
    final summary = await dataSource.read(
      sessionId: 'session-1',
      reprint: false,
    );

    // Assert
    expect(summary.externalWithdrawals, const [
      ClosingMovement(reason: 'Vecina', amount: 1250),
      ClosingMovement(reason: 'Evento', amount: 4000),
    ]);
    expect(summary.withdrawals, const [
      ClosingMovement(reason: 'Hielo', amount: -1000),
    ]);
    expect(summary.otherMovements, 0);
    int total(List<ClosingMovement> list) =>
        list.fold(0, (sum, movement) => sum + movement.amount);
    expect(
      summary.openingFloat +
          summary.cashSales +
          summary.cashTabPayments +
          summary.voids +
          total(summary.cashDeposits) +
          total(summary.externalWithdrawals) +
          total(summary.withdrawals) +
          summary.returnableRefunds +
          summary.otherMovements,
      summary.expectedAmount,
    );
  });

  test('BR-74: what went on the tab is sold, and what was paid of it is '
      'apart by method, without the voided', () async {
    // Arrange
    await closedSession(
      'session-1',
      openedAt: morning,
      closedAt: morning + hour,
      expected: 5000 + 1000,
    );
    await insertTestCustomer(db);
    await sale(
      1,
      merchandise: 3200,
      payments: {'cash': 1000, 'tab': 2200},
      customerId: 'customer-1',
    );
    await paidTab(PaymentMethod.yape, 500);
    await paidTab(PaymentMethod.yape, 300);
    await paidTab(PaymentMethod.cash, 900, voided: true);

    // Act
    final summary = await dataSource.read(
      sessionId: 'session-1',
      reprint: false,
    );

    // Assert
    expect(summary.totalSold, 3200);
    expect(
      summary.payments.last,
      const ReceiptPayment(method: PaymentMethod.tab, amount: 2200),
    );
    expect(summary.tabPayments, const [
      ReceiptPayment(method: PaymentMethod.yape, amount: 800),
    ]);
    expect(summary.totalTabPaid, 800);
  });

  test('S3 of the PR #16 audit: should reprint a close with the threshold it '
      'was made with, not the one in force now', () async {
    // Arrange — sales of S/ 3 and S/ 6; the close split them at S/ 5.
    await closedSession(
      'session-1',
      openedAt: morning,
      closedAt: morning + hour,
    );
    await db.customStatement(
      'UPDATE cash_sessions SET consolidated_boleta_threshold = 500, '
      'consolidated_boleta_amount = 300 '
      "WHERE id = 'session-1'",
    );
    await sale(1, merchandise: 300, payments: {'yape': 300});
    await sale(2, merchandise: 600, payments: {'yape': 600});
    // The threshold is raised afterwards.
    await db.customStatement(
      "UPDATE parameters SET value = 1000 WHERE key = 'document_threshold'",
    );

    // Act
    final summary = await dataSource.read(
      sessionId: 'session-1',
      reprint: true,
    );

    // Assert
    expect(summary.undocumented.threshold, 500);
    expect(summary.undocumented.smallCount, 1);
    expect(summary.undocumented.smallAmount, 300);
    expect(summary.undocumented.largeCount, 1);
    expect(summary.undocumented.largeAmount, 600);
  });

  test('should read the threshold in force for a close made before v7, '
      'which stored none', () async {
    // Arrange
    await closedSession(
      'session-1',
      openedAt: morning,
      closedAt: morning + hour,
    );
    await sale(1, merchandise: 600, payments: {'yape': 600});
    await db.customStatement(
      "UPDATE parameters SET value = 1000 WHERE key = 'document_threshold'",
    );

    // Act
    final summary = await dataSource.read(
      sessionId: 'session-1',
      reprint: true,
    );

    // Assert
    expect(summary.undocumented.threshold, 1000);
    expect(summary.undocumented.smallCount, 1);
  });

  test('with no id, should read the close that ended last, its own '
      'movements only', () async {
    // Arrange — inserted in the other order.
    await closedSession(
      'newer',
      openedAt: morning + 3 * hour,
      closedAt: morning + 4 * hour,
    );
    await closedSession(
      'older',
      openedAt: morning,
      closedAt: morning + hour,
      expected: 5000 - 1000,
      counted: 5000 - 1000,
    );
    await movement('m1', 'older', 'withdrawal', -1000, reason: 'Hielo');

    // Act
    final summary = await dataSource.read(sessionId: null, reprint: true);

    // Assert
    expect(summary.closedAt, morning + 4 * hour);
    expect(summary.withdrawals, isEmpty);
  });

  test('should refuse when nothing is closed, the open session '
      'included', () async {
    // Arrange
    await db.customStatement(
      'INSERT INTO cash_sessions (id, created_at, updated_at, opened_at, '
      "opening_float, status, opened_by_user_id) VALUES ('session-1', 1, 1, "
      "$morning, 5000, 'open', 'user-admin')",
    );

    // Act & assert
    for (final id in ['session-1', null]) {
      await expectLater(
        dataSource.read(sessionId: id, reprint: false),
        throwsA(
          isA<AppError>().having(
            (e) => e.message,
            'message',
            PrintingStrings.closeNotFound,
          ),
        ),
      );
    }
  });
}
