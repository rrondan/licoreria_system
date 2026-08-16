import 'package:drift/drift.dart';
import 'package:licoreria_system/core/database/table_mixins.dart';
import 'package:licoreria_system/core/database/tables/packagings_table.dart';
import 'package:licoreria_system/core/database/tables/products_table.dart';
import 'package:licoreria_system/core/database/tables/purchases_table.dart';

/// What arrived, in the packaging it arrived in.
///
/// `applied_factor` is a **snapshot** of the packaging's factor at the moment of
/// purchase. Without it, changing a `Paquete x15` to x12 next year would silently
/// rewrite what last year's intake meant, and the weighted average cost computed
/// from it (BR-61) would stop reconciling with the stock movements it produced.
class PurchaseLinesTable extends Table with AuditedTable {
  @override
  String get tableName => 'purchase_lines';

  TextColumn get purchaseId => text().references(PurchasesTable, #id)();

  TextColumn get productId => text().references(ProductsTable, #id)();

  /// The packaging it arrived in — a pack, a crate, a box.
  TextColumn get packagingId => text().references(PackagingsTable, #id)();

  /// How many packs. Five packs of fifteen is `5` here.
  IntColumn get packagingQuantity => integer()();

  /// **Snapshot** of `packagings.factor`.
  IntColumn get appliedFactor => integer()();

  /// `packaging_quantity × applied_factor`. Denormalized on purpose: it is what
  /// the stock movement carries, and recomputing it from a join would reintroduce
  /// the dependency the snapshot exists to break.
  IntColumn get baseQuantity => integer()();

  /// Céntimos per base unit.
  IntColumn get baseUnitCost => integer()();

  IntColumn get subtotal => integer()();
}
