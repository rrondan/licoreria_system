import 'package:drift/drift.dart';
import 'package:licoreria_system/core/database/table_mixins.dart';
import 'package:licoreria_system/core/database/tables/packagings_table.dart';
import 'package:licoreria_system/core/database/tables/products_table.dart';

/// **This table is the source of truth for inventory.**
///
/// `products.current_stock` is a derived cache, updated in the same transaction that
/// inserts the movement (BR-60). INV-18 is the most important invariant in the
/// system and the least verifiable by constraint: it is an aggregation, so it is
/// upheld by the transaction and by `recalculateStock()`, which rebuilds the cache
/// from these rows.
///
/// Returnables move through this same table, because they are products.
///
/// Two row `CHECK`s live here:
///
/// - **INV-19** — shrinkage, adjustment, own use and external withdrawal require a
///   written reason (BR-62). These are the four ways to reduce stock without a sale,
///   and therefore the four that lend themselves to covering a shortfall.
/// - **INV-21** — `reference_type` is null or from the list. Written as
///   `IS NULL OR ... IN (...)` on purpose: `x IN (NULL)` is never true in SQL, and a
///   `CHECK` on a nullable column passes by evaluating to `UNKNOWN` rather than
///   because of the `NULL` in the list. The explicit form says what it means.
@TableIndex(name: 'idx_stock_movement_product', columns: {#productId})
@TableIndex(name: 'idx_stock_movement_occurred', columns: {#occurredAt})
@TableIndex(
  name: 'idx_stock_movement_reference',
  columns: {#referenceType, #referenceId},
)
class StockMovementsTable extends Table with AuditedTable {
  @override
  String get tableName => 'stock_movements';

  TextColumn get productId => text().references(ProductsTable, #id)();

  TextColumn get type => text()();

  /// **Signed**: positive in, negative out. Base units always (BR-01).
  ///
  /// A `purchase` movement is positive for what a line brings in, and
  /// negative for the empties handed to the supplier (BR-32): that one has no
  /// packaging and no [baseUnitCost], and no average cost reads it. So a sum of
  /// the `purchase` movements is not what was bought; `purchases.total` is.
  IntColumn get baseQuantity => integer()();

  TextColumn get packagingId =>
      text().nullable().references(PackagingsTable, #id)();

  IntColumn get packagingQuantity => integer().nullable()();

  /// Céntimos. Present on a `purchase` line's movement, the only kind that
  /// recomputes the weighted average cost (BR-61) — NULL on the empties a
  /// purchase hands to the supplier —, and on `shrinkage`, `own_use` and
  /// `external_withdrawal`, as a snapshot of `products.average_cost` when the
  /// goods left (BR-62). 0 is a cost not known yet.
  IntColumn get baseUnitCost => integer().nullable()();

  TextColumn get referenceType => text().nullable()();

  /// Id of the sale or purchase that originated the movement.
  TextColumn get referenceId => text().nullable()();

  TextColumn get reason => text().nullable()();

  IntColumn get occurredAt => integer()();

  @override
  List<String> get customConstraints => const [
    "CHECK (type IN ('opening_stock', 'purchase', 'sale', 'void', 'shrinkage', "
        "'adjustment', 'own_use', 'external_withdrawal', 'returnable_refund'))",
    // INV-21 — reference_type is null or from the list.
    'CHECK (reference_type IS NULL OR reference_type IN '
        "('sale', 'purchase', 'void'))",
    // INV-19 — the four types that reduce stock without a sale need a reason.
    "CHECK (type NOT IN ('shrinkage', 'adjustment', 'own_use', "
        "'external_withdrawal') OR reason IS NOT NULL)",
  ];
}
