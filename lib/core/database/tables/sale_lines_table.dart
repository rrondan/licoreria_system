import 'package:drift/drift.dart';
import 'package:licoreria_system/core/database/table_mixins.dart';
import 'package:licoreria_system/core/database/tables/packagings_table.dart';
import 'package:licoreria_system/core/database/tables/products_table.dart';
import 'package:licoreria_system/core/database/tables/sales_table.dart';

/// Each row of a sale — and the table every historical report reads.
///
/// **The snapshot columns are the whole point of this table.** `product_name`,
/// `packaging_name`, `factor`, `unit_price`, `applied_chilled_surcharge` and
/// `base_unit_cost` are copied at sale time and are **never recomputed by join**. If
/// the price of the Pilsen goes up tomorrow, March's report does not change. Reading
/// a historical report through a live join to `products` is prohibition 9 of
/// `CLAUDE.md`, and it is the failure that breaks reports silently, months later.
///
/// `product_id` and `packaging_id` are kept for traceability. The reports group a
/// product's lines by `product_id`, so that a rename does not split it, and name
/// the row with the latest `product_name` sold (BR-100). That is grouping, never a
/// join for a figure.
///
/// Line formula:
/// ```
/// subtotal = (unit_price + (is_chilled ? applied_chilled_surcharge : 0))
///            × packaging_quantity
/// ```
/// The surcharge is stored apart rather than folded into `unit_price` (BR-18) so the
/// store can report how much revenue comes from selling chilled alone — which is one
/// of the six reports of BR-101.
///
/// **`idx_sale_line_sale`** (v6, PR #11 review): a sale's lines are read by sale,
/// for the sales list and the void.
@TableIndex(name: 'idx_sale_line_sale', columns: {#saleId})
class SaleLinesTable extends Table with AuditedTable {
  @override
  String get tableName => 'sale_lines';

  TextColumn get saleId => text().references(SalesTable, #id)();

  /// Traceability, and what the reports group by. **Never a join to `products`
  /// for a figure** — prohibition 9.
  TextColumn get productId => text().references(ProductsTable, #id)();

  /// Traceability only.
  TextColumn get packagingId => text().references(PackagingsTable, #id)();

  /// **Snapshot.**
  TextColumn get productName => text()();

  /// **Snapshot.**
  TextColumn get packagingName => text()();

  /// **Snapshot** of the packaging's factor at sale time.
  IntColumn get factor => integer()();

  IntColumn get packagingQuantity => integer()();

  /// `packaging_quantity × factor`.
  IntColumn get baseQuantity => integer()();

  /// **Snapshot**, céntimos, the ambient price.
  IntColumn get unitPrice => integer()();

  BoolColumn get isChilled => boolean().withDefault(const Constant(false))();

  /// **Snapshot**, céntimos per packaging. Does not scale with [factor] (BR-16).
  IntColumn get appliedChilledSurcharge =>
      integer().withDefault(const Constant(0))();

  IntColumn get subtotal => integer()();

  /// **Snapshot** of `products.average_cost` — this is what makes historical gross
  /// margin computable at all.
  IntColumn get baseUnitCost => integer()();

  /// `true` if this line is a returnable deposit rather than merchandise. Deposits
  /// are reported apart from revenue (BR-103): a deposit is money that may go back
  /// out.
  BoolColumn get isReturnableLine =>
      boolean().withDefault(const Constant(false))();
}
