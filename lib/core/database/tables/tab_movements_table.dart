import 'package:drift/drift.dart';
import 'package:licoreria_system/core/database/table_mixins.dart';
import 'package:licoreria_system/core/database/tables/customers_table.dart';
import 'package:licoreria_system/core/database/tables/sales_table.dart';

/// Movements of a customer's tab — *"fiado"*.
///
/// Never `Credit`: `Tab` is what a neighbourhood store's informal running balance
/// is, and `Credit` suggests a formal facility with terms. It is in the false
/// friends table for that reason.
///
/// Payments are **not applied to specific sales** (BR-83). The balance is a single
/// number per customer, and INV-22 says that number reconciles to charges minus
/// payments — the same derived-cache relationship as stock and its movements.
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

  TextColumn get notes => text().nullable()();

  @override
  List<String> get customConstraints => const [
    "CHECK (type IN ('charge', 'payment'))",
  ];
}
