import 'package:drift/drift.dart';
import 'package:licoreria_system/core/database/converters/cash_movement_type_converter.dart';
import 'package:licoreria_system/core/database/table_mixins.dart';
import 'package:licoreria_system/core/database/tables/cash_sessions_table.dart';
import 'package:licoreria_system/core/database/tables/sales_table.dart';
import 'package:licoreria_system/core/database/tables/tab_movements_table.dart';
import 'package:licoreria_system/core/database/tables/users_table.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement.dart';

/// **Cash** movements only.
///
/// Yape, Plin and card live in `sale_payments` and are reported separately; they do
/// not affect the physical count of the drawer (BR-71). Putting them here would make
/// the expected amount disagree with what she counts, which is the one number the
/// whole cash feature exists to get right.
///
/// `expected_amount = opening_float + SUM(amount)`.
///
/// **INV-16** is a row `CHECK`: withdrawals, cash deposits, voids and external
/// withdrawals require a written reason (BR-73). These four are the ways money
/// leaves or enters without a sale, and therefore the ways a shortfall could be
/// covered. Taking cash out to pay a supplier is a `withdrawal` with a reason, not a
/// discrepancy — and the difference between those two is the reason field.
///
/// **`idx_cash_movement_session`** (v5, D10): the movement list and the expected
/// amount filter by session on every write, and every cash sale adds a row.
@TableIndex(name: 'idx_cash_movement_session', columns: {#cashSessionId})
@UseRowClass(CashMovement, generateInsertable: true)
class CashMovementsTable extends Table with AuditedTable {
  @override
  String get tableName => 'cash_movements';

  TextColumn get cashSessionId => text().references(CashSessionsTable, #id)();

  TextColumn get type => text().map(const CashMovementTypeConverter())();

  /// Céntimos, **signed**: positive in, negative out.
  IntColumn get amount => integer()();

  TextColumn get saleId => text().nullable().references(SalesTable, #id)();

  TextColumn get reason => text().nullable()();

  IntColumn get occurredAt => integer()();

  /// Who recorded the movement (BR-112). Added in v3 by rebuilding the table.
  TextColumn get userId => text().references(UsersTable, #id)();

  /// The tab payment behind a `tab_payment`, and behind the `void` that takes it
  /// back (BR-83). Added in v8.
  TextColumn get tabMovementId =>
      text().nullable().references(TabMovementsTable, #id)();

  @override
  List<String> get customConstraints => const [
    // `void` is spelled the same here, in stock_movements.type and in
    // stock_movements.reference_type. Same event, three tables that get queried
    // together; two spellings would be a bug waiting in a JOIN.
    "CHECK (type IN ('sale', 'void', 'withdrawal', 'cash_deposit', "
        "'tab_payment', 'returnable_refund', 'external_withdrawal'))",
    // INV-16 — the four types that move money without a sale need a reason.
    "CHECK (type NOT IN ('withdrawal', 'cash_deposit', 'void', "
        "'external_withdrawal') OR reason IS NOT NULL)",
  ];
}
