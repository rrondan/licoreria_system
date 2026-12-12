import 'package:drift/drift.dart' show Value;
import 'package:licoreria_system/core/boleta/undocumented_sales.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/utils/business_day.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement_type.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_session.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_session_status.dart';
import 'package:licoreria_system/features/cash/domain/entities/open_cash_session.dart';

import 'boleta_fixtures.dart';
import 'fake_clock.dart';

/// 2026-12-10 10:00 local, the time `FakeClock` starts at — a business-day
/// morning, well past the 05:00 cutoff.
final int morning = tenAm.millisecondsSinceEpoch;

/// An open session with sensible defaults, overridable one field at a time.
CashSession buildCashSession({
  String id = 'session-1',
  int? openedAt,
  int openingFloat = 5000,
  String openedByUserId = 'user-admin',
}) => CashSession(
  id: id,
  openedAt: openedAt ?? morning,
  openingFloat: openingFloat,
  closedAt: null,
  expectedAmount: null,
  countedAmount: null,
  variance: null,
  status: CashSessionStatus.open,
  notes: null,
  consolidatedBoletaSeries: null,
  consolidatedBoletaNumber: null,
  consolidatedBoletaAmount: null,
  consolidatedBoletaThreshold: null,
  openedByUserId: openedByUserId,
  closedByUserId: null,
  createdAt: openedAt ?? morning,
  updatedAt: openedAt ?? morning,
  deletedAt: null,
);

/// A movement of [type], signed as stored.
CashMovement buildCashMovement({
  String id = 'movement-1',
  String cashSessionId = 'session-1',
  CashMovementType type = CashMovementType.cashDeposit,
  int amount = 1000,
  String? reason = 'Sencillo',
  String? saleId,
  int? occurredAt,
  String userId = 'user-admin',
}) => CashMovement(
  id: id,
  cashSessionId: cashSessionId,
  type: type,
  amount: amount,
  saleId: saleId,
  reason: reason,
  occurredAt: occurredAt ?? morning,
  userId: userId,
  tabMovementId: null,
  createdAt: occurredAt ?? morning,
  updatedAt: occurredAt ?? morning,
  deletedAt: null,
);

/// The open session as the screen sees it.
OpenCashSession buildOpenSession({
  CashSession? session,
  List<CashMovement> movements = const [],
  int cutoffMinutes = BusinessDay.defaultCutoffMinutes,
  Map<String, String> userNames = const {'user-admin': 'Rosa'},
  Map<String, int> receiptNumbers = const {},
  Map<String, String> tabCustomerNames = const {},
  UndocumentedSales undocumented = noUndocumentedSales,
}) => OpenCashSession(
  session: session ?? buildCashSession(),
  movements: movements,
  cutoffMinutes: cutoffMinutes,
  userNames: userNames,
  receiptNumbers: receiptNumbers,
  tabCustomerNames: tabCustomerNames,
  undocumented: undocumented,
  boletaBook: testBoletaBook,
);

/// A user row, for the foreign keys every cash row carries (BR-112).
Future<void> insertTestUser(
  AppDatabase db, {
  String id = 'user-admin',
  String name = 'Rosa',
  String role = 'admin',
}) => db
    .into(db.usersTable)
    .insert(
      UsersTableCompanion.insert(
        id: Value(id),
        name: name,
        role: role,
        pinHash: 'hash',
        pinSalt: 'salt',
        createdAt: 1,
        updatedAt: 1,
      ),
    );
