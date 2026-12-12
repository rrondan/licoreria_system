import 'package:drift/drift.dart' show Value;
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/core/tab/tab_movement_type.dart';
import 'package:licoreria_system/features/customers/domain/entities/customer.dart';
import 'package:licoreria_system/features/customers/domain/entities/tab_movement.dart';

import 'cash_fixtures.dart';

/// A customer allowed a tab with no limit and nothing owed.
Customer buildCustomer({
  String id = 'customer-1',
  String name = 'Cliente Uno',
  String? phone,
  bool tabEnabled = true,
  int creditLimit = 0,
  int tabBalance = 0,
  String? notes,
}) => Customer(
  id: id,
  name: name,
  idNumber: null,
  phone: phone,
  tabEnabled: tabEnabled,
  creditLimit: creditLimit,
  tabBalance: tabBalance,
  notes: notes,
  createdAt: 1,
  updatedAt: 1,
  deletedAt: null,
);

/// A payment of the open session, in cash, taken by the administrator.
TabMovement buildTabPayment({
  String id = 'payment-1',
  int amount = 1000,
  PaymentMethod method = PaymentMethod.cash,
  String userId = 'user-admin',
  String userName = 'Rosa',
  bool isOfOpenSession = true,
  bool isOfEarlierDaySession = false,
  String? voidReason,
}) => TabMovement(
  id: id,
  type: TabMovementType.payment,
  amount: amount,
  occurredAt: morning,
  receiptNumber: null,
  notes: null,
  method: method,
  userId: userId,
  userName: userName,
  isOfOpenSession: isOfOpenSession,
  isOfEarlierDaySession: isOfEarlierDaySession,
  voidedAt: voidReason == null ? null : morning,
  voidReason: voidReason,
  voidedByName: voidReason == null ? null : 'Rosa',
);

/// The charge of sale [receiptNumber], or what was owed before when it is
/// `null` (BR-84).
TabMovement buildTabCharge({
  String id = 'charge-1',
  int amount = 3200,
  int? receiptNumber = 7,
  String? notes,
  String? voidReason,
}) => TabMovement(
  id: id,
  type: TabMovementType.charge,
  amount: amount,
  occurredAt: morning,
  receiptNumber: receiptNumber,
  notes: notes,
  method: null,
  userId: 'user-admin',
  userName: 'Rosa',
  isOfOpenSession: false,
  isOfEarlierDaySession: false,
  voidedAt: voidReason == null ? null : morning,
  voidReason: voidReason,
  voidedByName: voidReason == null ? null : 'Rosa',
);

/// A `customers` row. Its balance only moves with its tab movements (INV-22).
Future<void> insertTestCustomer(
  AppDatabase db, {
  String id = 'customer-1',
  String name = 'Cliente Uno',
  bool tabEnabled = true,
  int creditLimit = 0,
}) => db
    .into(db.customersTable)
    .insert(
      CustomersTableCompanion.insert(
        id: Value(id),
        name: name,
        tabEnabled: Value(tabEnabled),
        creditLimit: Value(creditLimit),
        createdAt: 1,
        updatedAt: 1,
      ),
    );

/// What customer [id] owes.
Future<int> balanceOf(AppDatabase db, [String id = 'customer-1']) async =>
    (await (db.select(
      db.customersTable,
    )..where((c) => c.id.equals(id))).getSingle()).tabBalance;
