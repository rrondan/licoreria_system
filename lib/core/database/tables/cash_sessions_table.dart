import 'package:drift/drift.dart';
import 'package:licoreria_system/core/database/table_mixins.dart';
import 'package:licoreria_system/core/database/tables/users_table.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_session.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_session_status.dart';

/// The period between opening and closing the register — F6.
///
/// **INV-15 is the neatest index in the schema**: a unique index on `status`,
/// restricted to rows where `status = 'open'`. Because the indexed value is constant
/// inside the subset, uniqueness of that value forces uniqueness of the whole
/// subset — at most one open session in the entire table, enforced by SQLite rather
/// than by remembering to check.
///
/// **INV-17** is a row `CHECK`: a closed session must carry its counted amount,
/// expected amount, variance and close timestamp. A session marked closed with a
/// null count is a day whose drawer was never reconciled, and it would be
/// indistinguishable afterwards from one that balanced.
///
/// The three `consolidated_boleta_*` columns close BR-43. Undocumented sales are
/// consolidated into a single Boleta from the physical book at the close of the
/// **business day**; the system computes the amount and she writes the Boleta. Before
/// these columns existed the amount was computed and then lost, with no way to know
/// whether the Boleta was ever issued. They are nullable because a day with no
/// undocumented sales produces none.
@UseRowClass(CashSession, generateInsertable: true)
@TableIndex.sql('''
  CREATE UNIQUE INDEX idx_cash_session_open
    ON cash_sessions(status)
    WHERE status = 'open';
''')
class CashSessionsTable extends Table with AuditedTable {
  @override
  String get tableName => 'cash_sessions';

  IntColumn get openedAt => integer()();

  /// Céntimos placed in the drawer when opening.
  IntColumn get openingFloat => integer()();

  IntColumn get closedAt => integer().nullable()();

  /// `opening_float + SUM(cash_movements.amount)`, computed at close. Cash only —
  /// Yape, Plin and card do not touch the physical drawer (BR-71).
  IntColumn get expectedAmount => integer().nullable()();

  IntColumn get countedAmount => integer().nullable()();

  /// `counted − expected`. May be negative, and is **recorded rather than
  /// corrected** (BR-72). The system does not adjust numbers.
  IntColumn get variance => integer().nullable()();

  TextColumn get status => textEnum<CashSessionStatus>()();

  TextColumn get notes => text().nullable()();

  TextColumn get consolidatedBoletaSeries => text().nullable()();

  TextColumn get consolidatedBoletaNumber => text().nullable()();

  IntColumn get consolidatedBoletaAmount => integer().nullable()();

  /// The `document_threshold` (céntimos) in force when the session closed. A
  /// reprint splits "up to / over" with it, so a threshold changed later does
  /// not change a close already made (audit of PR #16, S3). Added in v7; null
  /// on a session closed before it with no consolidated Boleta.
  IntColumn get consolidatedBoletaThreshold => integer().nullable()();

  /// Who opened the session (BR-112). Added in v3 by rebuilding the table.
  TextColumn get openedByUserId => text().references(UsersTable, #id)();

  /// Who closed it and counted. Required once closed — part of INV-17.
  TextColumn get closedByUserId =>
      text().nullable().references(UsersTable, #id)();

  @override
  List<String> get customConstraints => const [
    "CHECK (status IN ('open', 'closed'))",
    // INV-17 — a closed session has a counted amount, a variance and, since
    // v3, the user who closed it.
    "CHECK (status = 'open' OR (counted_amount IS NOT NULL "
        'AND variance IS NOT NULL AND expected_amount IS NOT NULL '
        'AND closed_at IS NOT NULL AND closed_by_user_id IS NOT NULL))',
  ];
}
