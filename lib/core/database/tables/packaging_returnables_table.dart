import 'package:drift/drift.dart';
import 'package:licoreria_system/core/database/table_mixins.dart';
import 'package:licoreria_system/core/database/tables/packagings_table.dart';
import 'package:licoreria_system/core/database/tables/products_table.dart';

/// Which returnables a packaging implies — BR-31.
///
/// A bridge table rather than a column, because a crate of beer involves **two**
/// distinct returnables: 12 bottles and 1 crate. A single foreign key could not say
/// that, and the seeded `Pilsen 650ml → Jaba x12` is exactly this case.
///
/// Each returnable's deposit is the `price` of its own packaging with factor 1
/// (BR-30), so no amount is stored here — only how many of each.
///
/// **INV-08 is not enforced here.** Its two clauses — that
/// `returnable_product_id` points at a product with `is_returnable = 1`, and that
/// the same returnable is not repeated within one packaging — are declared in
/// `04-invariants.md` as *code, in the repository*, in Phase 1. The second clause is
/// conditional uniqueness and would fit a partial unique index; the mechanism a
/// declared invariant uses is not something to change quietly while implementing it,
/// so it is left as declared and raised for review instead.
class PackagingReturnablesTable extends Table with AuditedTable {
  @override
  String get tableName => 'packaging_returnables';

  TextColumn get packagingId => text().references(PackagingsTable, #id)();

  /// Must reference a product with `is_returnable = 1` — INV-08, Phase 1.
  TextColumn get returnableProductId => text().references(ProductsTable, #id)();

  /// How many units of that returnable the packaging implies: 12 bottles, 1 crate.
  IntColumn get quantity => integer().check(quantity.isBiggerThanValue(0))();
}
