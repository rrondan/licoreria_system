import 'package:drift/drift.dart';
import 'package:licoreria_system/core/database/table_mixins.dart';
import 'package:licoreria_system/core/database/tables/cash_sessions_table.dart';
import 'package:licoreria_system/core/database/tables/customers_table.dart';
import 'package:licoreria_system/core/database/tables/sales_table.dart';
import 'package:licoreria_system/core/database/tables/users_table.dart';

/// Movements of a customer's tab — *"fiado"*.
///
/// Never `Credit`: `Tab` is what a neighbourhood store's informal running balance
/// is, and `Credit` suggests a formal facility with terms. It is in the false
/// friends table for that reason.
///
/// Payments are **not applied to specific sales** (BR-83). The balance is a single
/// number per customer, and INV-22 says that number reconciles to charges minus
/// payments — the same derived-cache relationship as stock and its movements.
///
/// **A voided movement stays and leaves the balance** (BR-24, BR-83): it is marked,
/// as a voided sale is, never deleted and never reversed by a second row.
///
/// Until v8 nothing wrote this table; v8 added how a payment was made, its
/// session, who recorded each movement and the void, by rebuilding it.
@TableIndex(name: 'idx_tab_movement_customer', columns: {#customerId})
@TableIndex(name: 'idx_tab_movement_session', columns: {#cashSessionId})
class TabMovementsTable extends Table with AuditedTable {
  @override
  String get tableName => 'tab_movements';

  TextColumn get customerId => text().references(CustomersTable, #id)();

  /// `charge` increases the balance, `payment` reduces it.
  TextColumn get type => text()();

  /// Céntimos, **always positive**. The sign comes from [type], not from the
  /// amount, so a `charge` of −50 cannot express a payment by accident.
  IntColumn get amount => integer().check(amount.isBiggerThanValue(0))();

  /// Present on a `charge` originated by a sale.
  TextColumn get saleId => text().nullable().references(SalesTable, #id)();

  IntColumn get occurredAt => integer()();

  /// Required on a `charge` with no sale: what was owed before the system
  /// (BR-84).
  TextColumn get notes => text().nullable()();

  /// How a `payment` was made. `null` on a `charge`.
  TextColumn get method => text().nullable()();

  /// The session a `payment` was taken in (BR-83). `null` on a `charge`: its
  /// sale has its own, and what was owed before belongs to none.
  TextColumn get cashSessionId =>
      text().nullable().references(CashSessionsTable, #id)();

  /// Who recorded it (BR-112).
  TextColumn get userId => text().references(UsersTable, #id)();

  IntColumn get voidedAt => integer().nullable()();

  TextColumn get voidReason => text().nullable()();

  TextColumn get voidedByUserId =>
      text().nullable().references(UsersTable, #id)();

  @override
  List<String> get customConstraints => const [
    "CHECK (type IN ('charge', 'payment'))",
    "CHECK (method IS NULL OR method IN ('cash', 'yape', 'plin', 'card'))",
    "CHECK ((type = 'payment') = (method IS NOT NULL))",
    "CHECK ((type = 'payment') = (cash_session_id IS NOT NULL))",
    "CHECK (type = 'payment' OR sale_id IS NOT NULL OR notes IS NOT NULL)",
    'CHECK ((voided_at IS NULL) = (void_reason IS NULL))',
    'CHECK ((voided_at IS NULL) = (voided_by_user_id IS NULL))',
  ];
}
