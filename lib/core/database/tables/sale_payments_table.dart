import 'package:drift/drift.dart';
import 'package:licoreria_system/core/database/table_mixins.dart';
import 'package:licoreria_system/core/database/tables/sales_table.dart';

/// How a sale was paid. Mixed payment is one sale with several rows.
///
/// **INV-10 — the payments sum exactly to the total — cannot be a constraint.** It
/// is an aggregation over this table compared against a column of another, which no
/// `CHECK` reaches. It is verified inside the sale transaction before committing
/// (BR-22), and it is Phase 2.
///
/// Only `cash` enters the cash count (BR-71). Yape, Plin and card are recorded and
/// reported separately but never touch the physical drawer, and `tab` generates no
/// cash movement at all (BR-81) — the tab *payment* does, later.
///
/// **`idx_sale_payment_sale`** (v6, PR #11 review): read by sale, as the lines are.
@TableIndex(name: 'idx_sale_payment_sale', columns: {#saleId})
class SalePaymentsTable extends Table with AuditedTable {
  @override
  String get tableName => 'sale_payments';

  TextColumn get saleId => text().references(SalesTable, #id)();

  TextColumn get method => text()();

  /// Céntimos. Change is computed, shown, and **not persisted** (BR-22).
  IntColumn get amount => integer()();

  @override
  List<String> get customConstraints => const [
    "CHECK (method IN ('cash', 'yape', 'plin', 'card', 'tab'))",
  ];
}
