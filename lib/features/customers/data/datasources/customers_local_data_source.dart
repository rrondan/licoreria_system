import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/datasources/base_local_data_source.dart';
import 'package:licoreria_system/core/datasources/cash_session_local_data_source.dart';
import 'package:licoreria_system/core/datasources/tab_local_data_source.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/core/tab/tab_movement_type.dart';
import 'package:licoreria_system/core/utils/clock.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/core/utils/search_text.dart';
import 'package:licoreria_system/features/customers/constants/customers_strings.dart';
import 'package:licoreria_system/features/customers/domain/entities/customer.dart';
import 'package:licoreria_system/features/customers/domain/entities/tab_movement.dart';
import 'package:licoreria_system/features/customers/domain/usecases/customer_input_rules.dart';

/// Registers customers, takes their tab payments and records what they owed
/// before — F9, BR-80 to BR-84.
///
/// Every movement goes through [TabLocalDataSource], which keeps the balance
/// (INV-22), and the cash of a payment through [CashSessionLocalDataSource],
/// so this feature names no cash type. The rules are here, inside the
/// transaction that writes, whatever the use case checked before.
@lazySingleton
class CustomersLocalDataSource extends BaseLocalDataSource {
  const CustomersLocalDataSource(
    super.database,
    this._clock,
    this._tab,
    this._sessions,
  );

  final Clock _clock;
  final TabLocalDataSource _tab;
  final CashSessionLocalDataSource _sessions;

  Stream<List<Customer>> watchCustomers() =>
      (database.select(database.customersTable)
            ..where((c) => c.deletedAt.isNull())
            ..orderBy([(c) => OrderingTerm(expression: c.id)]))
          .watch()
          .map((rows) => SearchText.alphabetical(rows, textOf: (c) => c.name));

  /// The session's business day is as of each emission, as the selling status
  /// is: [voidMovement] checks it again inside its transaction.
  Stream<List<TabMovement>> watchTab(String customerId) => database
      .customSelect(
        '''
        SELECT m.id, m.type, m.amount, m.occurred_at, m.notes, m.method,
               m.user_id, u.name AS user_name, s.receipt_number,
               m.voided_at, m.void_reason, v.name AS voided_by_name,
               COALESCE(c.status = 'open', 0) AS is_of_open_session
        FROM tab_movements m
        JOIN users u ON u.id = m.user_id
        LEFT JOIN users v ON v.id = m.voided_by_user_id
        LEFT JOIN sales s ON s.id = m.sale_id
        LEFT JOIN cash_sessions c ON c.id = m.cash_session_id
        WHERE m.customer_id = ? AND m.deleted_at IS NULL
        ORDER BY m.occurred_at DESC, m.rowid DESC
        ''',
        variables: [Variable<String>(customerId)],
        readsFrom: {
          database.tabMovementsTable,
          database.usersTable,
          database.salesTable,
          database.cashSessionsTable,
          database.storeTable,
        },
      )
      .watch()
      .asyncMap((rows) async {
        final session = await _sessions.openSession();
        final isEarlierDay =
            session != null && await _sessions.isFromEarlierDay(session);
        return [
          for (final row in rows) _movementOf(row, isEarlierDay: isEarlierDay),
        ];
      });

  static TabMovement _movementOf(QueryRow row, {required bool isEarlierDay}) =>
      TabMovement(
        id: row.read<String>('id'),
        type: TabMovementType.values.byName(row.read<String>('type')),
        amount: row.read<int>('amount'),
        occurredAt: row.read<int>('occurred_at'),
        receiptNumber: row.read<int?>('receipt_number'),
        notes: row.read<String?>('notes'),
        method: switch (row.read<String?>('method')) {
          null => null,
          final name => PaymentMethod.values.byName(name),
        },
        userId: row.read<String>('user_id'),
        userName: row.read<String>('user_name'),
        isOfOpenSession: row.read<bool>('is_of_open_session'),
        isOfEarlierDaySession:
            isEarlierDay && row.read<bool>('is_of_open_session'),
        voidedAt: row.read<int?>('voided_at'),
        voidReason: row.read<String?>('void_reason'),
        voidedByName: row.read<String?>('voided_by_name'),
      );

  /// See `CustomersRepository.saveCustomer`.
  Future<Customer> saveCustomer({
    required String? id,
    required String name,
    required String? phone,
    required bool tabEnabled,
    required int creditLimit,
    required String? notes,
  }) => transaction(() async {
    const context = 'saveCustomer';
    final now = _now();
    if (id == null) {
      final customer = await database
          .into(database.customersTable)
          .insertReturning(
            CustomersTableCompanion.insert(
              name: name,
              phone: Value(phone),
              tabEnabled: Value(tabEnabled),
              creditLimit: Value(creditLimit),
              notes: Value(notes),
              createdAt: now,
              updatedAt: now,
            ),
          );
      await _tab.writeCustomerOutbox(customer, operation: 'insert');
      return customer;
    }
    await _requireCustomer(id, context);
    await (database.update(
      database.customersTable,
    )..where((c) => c.id.equals(id))).write(
      CustomersTableCompanion(
        name: Value(name),
        phone: Value(phone),
        tabEnabled: Value(tabEnabled),
        creditLimit: Value(creditLimit),
        notes: Value(notes),
        updatedAt: Value(now),
      ),
    );
    final customer = await _requireCustomer(id, context);
    await _tab.writeCustomerOutbox(customer, operation: 'update');
    return customer;
  }, context: 'saveCustomer');

  /// See `CustomersRepository.recordPayment`.
  Future<void> recordPayment({
    required String customerId,
    required int amount,
    required PaymentMethod method,
    required String userId,
  }) => transaction(() async {
    const context = 'recordPayment';
    final customer = await _requireCustomer(customerId, context);
    if (amount > customer.tabBalance) {
      throw AppError.business(
        message: customer.tabBalance > 0
            ? AppStrings.replace(CustomersStrings.paymentTooLarge, {
                'balance': Money.format(customer.tabBalance),
              })
            : AppStrings.endSentence(CustomersStrings.owesNothing),
        code: 'BR-83',
        context: context,
      );
    }
    final session = await _sessions.openSession();
    if (session == null) {
      throw const AppError.business(
        message: CustomersStrings.noOpenSession,
        code: 'BR-20',
        context: context,
      );
    }
    if (await _sessions.isFromEarlierDay(session)) {
      throw const AppError.business(
        message: CustomersStrings.earlierDaySession,
        code: 'BR-76',
        context: context,
      );
    }
    final now = _now();
    final movementId = await _tab.recordPayment(
      customerId: customerId,
      amount: amount,
      method: method,
      sessionId: session.id,
      userId: userId,
      occurredAt: now,
    );
    // Only cash reaches the drawer (BR-71, BR-81).
    if (method == PaymentMethod.cash) {
      await _sessions.recordTabPayment(
        sessionId: session.id,
        tabMovementId: movementId,
        amount: amount,
        userId: userId,
        occurredAt: now,
      );
    }
  }, context: 'recordPayment');

  /// See `CustomersRepository.recordPriorDebt`.
  Future<void> recordPriorDebt({
    required String customerId,
    required int amount,
    required String notes,
    required String userId,
  }) => transaction(() async {
    await _requireCustomer(customerId, 'recordPriorDebt');
    await _tab.requireTabAllowed(customerId, context: 'recordPriorDebt');
    await _tab.recordCharge(
      customerId: customerId,
      amount: amount,
      userId: userId,
      occurredAt: _now(),
      notes: notes,
    );
  }, context: 'recordPriorDebt');

  /// See `CustomersRepository.voidMovement`. The reason is checked here too, as
  /// for a sale: the table only refuses a `NULL`.
  Future<void> voidMovement({
    required String movementId,
    required String reason,
    required String userId,
    required bool mayVoidOthers,
    required bool mayManageCustomers,
    required bool allowOverdraw,
  }) => transaction(() async {
    final unexplained = CustomerInputRules.reason(
      reason,
      context: 'voidMovement',
    );
    if (unexplained != null) throw unexplained;
    final movement =
        await (database.select(database.tabMovementsTable)
              ..where((m) => m.id.equals(movementId) & m.deletedAt.isNull()))
            .getSingleOrNull();
    if (movement == null) {
      throw _refusal(CustomersStrings.movementNotFound, 'not-found');
    }
    if (movement.voidedAt != null) {
      throw _refusal(CustomersStrings.alreadyVoided, 'BR-83');
    }
    if (movement.type == TabMovementType.charge.name) {
      if (movement.saleId != null) {
        throw _refusal(CustomersStrings.voidTheSale, 'BR-24');
      }
      if (!mayManageCustomers) {
        throw _refusal(AppStrings.needsAdministrator, 'BR-113');
      }
      await _tab.voidMovement(
        movementId,
        reason: reason,
        userId: userId,
        occurredAt: _now(),
      );
      return;
    }
    await _voidPayment(
      movement,
      reason: reason,
      userId: userId,
      mayVoidOthers: mayVoidOthers,
      allowOverdraw: allowOverdraw,
    );
  }, context: 'voidMovement');

  /// The rules of a sale's void (BR-24), on a tab payment (BR-83).
  Future<void> _voidPayment(
    TabMovementsTableData payment, {
    required String reason,
    required String userId,
    required bool mayVoidOthers,
    required bool allowOverdraw,
  }) async {
    if (payment.userId != userId && !mayVoidOthers) {
      throw _refusal(CustomersStrings.cannotVoidOthers, 'BR-110');
    }
    final session = await _sessions.openSession();
    if (session == null) {
      throw _refusal(CustomersStrings.voidPaymentOnlyOpenSession, 'BR-20');
    }
    if (session.id != payment.cashSessionId) {
      throw _refusal(CustomersStrings.voidPaymentOnlyOpenSession, 'BR-83');
    }
    if (await _sessions.isFromEarlierDay(session)) {
      throw _refusal(CustomersStrings.voidPaymentEarlierDay, 'BR-76');
    }
    final cash = payment.method == PaymentMethod.cash.name ? payment.amount : 0;
    final short = allowOverdraw
        ? null
        : await _sessions.expectedCashIfShort(session, cash);
    if (short != null) {
      throw _refusal(
        AppStrings.replace(CustomersStrings.voidOverdraw, {
          'expected': Money.format(short),
          'amount': Money.format(cash),
        }),
        'BR-77',
      );
    }
    final now = _now();
    await _tab.voidMovement(
      payment.id,
      reason: reason,
      userId: userId,
      occurredAt: now,
    );
    if (cash > 0) {
      await _sessions.recordTabPaymentVoid(
        sessionId: session.id,
        tabMovementId: payment.id,
        amount: cash,
        reason: reason,
        userId: userId,
        occurredAt: now,
      );
    }
  }

  static AppError _refusal(String message, String code) =>
      AppError.business(message: message, code: code, context: 'voidMovement');

  Future<Customer> _requireCustomer(String id, String context) async {
    final customer = await _tab.customer(id);
    if (customer != null) return customer;
    throw AppError.business(
      message: CustomersStrings.customerNotFound,
      code: 'not-found',
      context: context,
    );
  }

  int _now() => _clock.now().millisecondsSinceEpoch;
}
