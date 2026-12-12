import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/constants/tab_strings.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/datasources/base_local_data_source.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/core/tab/tab_customer.dart';
import 'package:licoreria_system/core/tab/tab_movement_type.dart';
import 'package:licoreria_system/core/utils/clock.dart';
import 'package:licoreria_system/core/utils/search_text.dart';
import 'package:licoreria_system/features/customers/domain/entities/customer.dart';

/// The one writer of `tab_movements` and of the balance they add up to —
/// INV-22. Shared by the sales feature, which charges a sale to a tab and
/// takes the charge back with a void, and the customers one, which records
/// payments and what was owed before, as `CashSessionLocalDataSource` is.
///
/// **The balance is summed again from the movements after each write**, never
/// added to: `customers.tab_balance` is a copy of that sum, so it cannot
/// drift from it.
///
/// Every method joins the transaction of whoever calls it, and every row
/// written leaves its `sync_outbox` row (ADR-0029).
@lazySingleton
class TabLocalDataSource extends BaseLocalDataSource {
  const TabLocalDataSource(super.database, this._clock, this._outbox);

  final Clock _clock;
  final OutboxWriter _outbox;

  static const String _entity = 'tab_movements';

  /// The customers who may take a charge (BR-80), by name.
  Future<List<TabCustomer>> tabCustomers() async {
    final rows =
        await (database.select(database.customersTable)
              ..where((c) => c.tabEnabled.equals(true) & c.deletedAt.isNull())
              ..orderBy([(c) => OrderingTerm(expression: c.id)]))
            .get();
    return [
      for (final row in SearchText.alphabetical(rows, textOf: (c) => c.name))
        TabCustomer(
          id: row.id,
          name: row.name,
          phone: row.phone,
          balance: row.tabBalance,
          creditLimit: row.creditLimit,
        ),
    ];
  }

  /// Refuses a charge to nobody (INV-23) or to a customer who may not take one
  /// (BR-80). Call it before writing the sale.
  Future<void> requireTabAllowed(
    String? customerId, {
    required String context,
  }) async {
    if (customerId == null) {
      throw AppError.validation(
        message: TabStrings.customerRequired,
        code: 'INV-23',
        context: context,
      );
    }
    final customer = await this.customer(customerId);
    if (customer == null || !customer.tabEnabled) {
      throw AppError.business(
        message: TabStrings.tabNotAllowed,
        code: 'BR-80',
        context: context,
      );
    }
  }

  Future<Customer?> customer(String id) => (database.select(
    database.customersTable,
  )..where((c) => c.id.equals(id) & c.deletedAt.isNull())).getSingleOrNull();

  /// A `charge`: the tab part of sale [saleId], or with no sale what the
  /// customer owed before the system, which [notes] explains (BR-84).
  Future<void> recordCharge({
    required String customerId,
    required int amount,
    required String userId,
    required int occurredAt,
    String? saleId,
    String? notes,
  }) => _record(
    customerId: customerId,
    type: TabMovementType.charge,
    amount: amount,
    userId: userId,
    occurredAt: occurredAt,
    saleId: saleId,
    notes: notes,
  );

  /// A `payment` (BR-83), taken in session [sessionId]. Returns its id, which
  /// its cash movement points at.
  Future<String> recordPayment({
    required String customerId,
    required int amount,
    required PaymentMethod method,
    required String sessionId,
    required String userId,
    required int occurredAt,
  }) => _record(
    customerId: customerId,
    type: TabMovementType.payment,
    amount: amount,
    method: method,
    sessionId: sessionId,
    userId: userId,
    occurredAt: occurredAt,
  );

  Future<String> _record({
    required String customerId,
    required TabMovementType type,
    required int amount,
    required String userId,
    required int occurredAt,
    String? saleId,
    String? notes,
    PaymentMethod? method,
    String? sessionId,
  }) async {
    final now = _clock.now().millisecondsSinceEpoch;
    final movement = await database
        .into(database.tabMovementsTable)
        .insertReturning(
          TabMovementsTableCompanion.insert(
            customerId: customerId,
            type: type.name,
            amount: amount,
            saleId: Value(saleId),
            occurredAt: occurredAt,
            notes: Value(notes),
            method: Value(method?.name),
            cashSessionId: Value(sessionId),
            userId: userId,
            createdAt: now,
            updatedAt: now,
          ),
        );
    await _outbox.write(
      entity: _entity,
      entityId: movement.id,
      operation: 'insert',
      payload: _movementPayload(movement),
    );
    await _refreshBalance(customerId);
    return movement.id;
  }

  /// Takes back the charge of voided sale [saleId] (BR-24).
  Future<void> voidSaleCharge({
    required String saleId,
    required String reason,
    required String userId,
    required int occurredAt,
  }) async {
    final charges =
        await (database.select(database.tabMovementsTable)..where(
              (m) =>
                  m.saleId.equals(saleId) &
                  m.voidedAt.isNull() &
                  m.deletedAt.isNull(),
            ))
            .get();
    for (final charge in charges) {
      await voidMovement(
        charge.id,
        reason: reason,
        userId: userId,
        occurredAt: occurredAt,
      );
    }
  }

  /// Marks movement [id] voided: it stays in the history and leaves the
  /// balance (BR-83).
  Future<void> voidMovement(
    String id, {
    required String reason,
    required String userId,
    required int occurredAt,
  }) async {
    await (database.update(
      database.tabMovementsTable,
    )..where((m) => m.id.equals(id))).write(
      TabMovementsTableCompanion(
        voidedAt: Value(occurredAt),
        voidReason: Value(reason),
        voidedByUserId: Value(userId),
        updatedAt: Value(_clock.now().millisecondsSinceEpoch),
      ),
    );
    final movement = await (database.select(
      database.tabMovementsTable,
    )..where((m) => m.id.equals(id))).getSingle();
    await _outbox.write(
      entity: _entity,
      entityId: id,
      operation: 'update',
      payload: _movementPayload(movement),
    );
    await _refreshBalance(movement.customerId);
  }

  /// INV-22.
  Future<void> _refreshBalance(String customerId) async {
    final sum = await database
        .customSelect(
          "SELECT COALESCE(SUM(CASE type WHEN 'charge' THEN amount "
          'ELSE -amount END), 0) AS balance FROM tab_movements '
          'WHERE customer_id = ? AND voided_at IS NULL AND deleted_at IS NULL',
          variables: [Variable<String>(customerId)],
        )
        .getSingle();
    await (database.update(
      database.customersTable,
    )..where((c) => c.id.equals(customerId))).write(
      CustomersTableCompanion(
        tabBalance: Value(sum.read<int>('balance')),
        updatedAt: Value(_clock.now().millisecondsSinceEpoch),
      ),
    );
    final row = await (database.select(
      database.customersTable,
    )..where((c) => c.id.equals(customerId))).getSingle();
    await writeCustomerOutbox(row, operation: 'update');
  }

  /// The `sync_outbox` row of [customer], the same whoever wrote it.
  Future<void> writeCustomerOutbox(
    Customer customer, {
    required String operation,
  }) => _outbox.write(
    entity: 'customers',
    entityId: customer.id,
    operation: operation,
    payload: {
      'id': customer.id,
      'name': customer.name,
      'idNumber': customer.idNumber,
      'phone': customer.phone,
      'tabEnabled': customer.tabEnabled,
      'creditLimit': customer.creditLimit,
      'tabBalance': customer.tabBalance,
      'notes': customer.notes,
      'createdAt': customer.createdAt,
      'updatedAt': customer.updatedAt,
      'deletedAt': customer.deletedAt,
    },
  );

  static Map<String, Object?> _movementPayload(TabMovementsTableData m) => {
    'id': m.id,
    'customerId': m.customerId,
    'type': m.type,
    'amount': m.amount,
    'saleId': m.saleId,
    'occurredAt': m.occurredAt,
    'notes': m.notes,
    'method': m.method,
    'cashSessionId': m.cashSessionId,
    'userId': m.userId,
    'voidedAt': m.voidedAt,
    'voidReason': m.voidReason,
    'voidedByUserId': m.voidedByUserId,
    'createdAt': m.createdAt,
    'updatedAt': m.updatedAt,
    'deletedAt': m.deletedAt,
  };
}
