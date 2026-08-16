import 'package:drift/drift.dart';
import 'package:licoreria_system/core/database/table_mixins.dart';
import 'package:licoreria_system/core/database/tables/packagings_table.dart';
import 'package:licoreria_system/core/database/tables/products_table.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_returnable.dart';

/// Which returnables a packaging implies — BR-31.
///
/// A bridge table rather than a column, because a crate of beer involves **two**
/// distinct returnables: 12 bottles and 1 crate. A single foreign key could not say
/// that, and the seeded `Pilsen 650ml → Jaba x12` is exactly this case.
///
/// Each returnable's deposit is the `price` of its own packaging with factor 1
/// (BR-30), so no amount is stored here — only how many of each.
///
/// `@UseRowClass` since 2026-08-16, when Phase 1 first needed to read and write
/// this table through the repository (ADR-0023) — Phase 0 never consumed it.
/// This is a codegen-level change only, not a schema one: it does not go through
/// `/drift-migration`.
///
/// **INV-08 is split across two mechanisms**, decided at `schemaVersion` 2
/// (`/drift-migration`, 2026-08-16). Its first clause — that
/// `returnable_product_id` points at a product with `is_returnable = 1` — stays
/// code in the repository, because it looks at another table and no trigger exists
/// for that. Its second clause — the same returnable not repeated within one
/// packaging — is conditional uniqueness, which `04-invariants.md` puts ahead of
/// code whenever it applies. The index below enforces it unconditionally: a seed
/// writing raw companions, a future caller bypassing the repository, or a migration
/// cannot skip it the way a repository-side check could.
@UseRowClass(PackagingReturnable, generateInsertable: true)
@TableIndex.sql('''
  CREATE UNIQUE INDEX idx_packaging_returnable
    ON packaging_returnables(packaging_id, returnable_product_id)
    WHERE deleted_at IS NULL;
''')
class PackagingReturnablesTable extends Table with AuditedTable {
  @override
  String get tableName => 'packaging_returnables';

  TextColumn get packagingId => text().references(PackagingsTable, #id)();

  /// Must reference a product with `is_returnable = 1` — INV-08, Phase 1.
  TextColumn get returnableProductId => text().references(ProductsTable, #id)();

  /// How many units of that returnable the packaging implies: 12 bottles, 1 crate.
  IntColumn get quantity => integer().check(quantity.isBiggerThanValue(0))();
}
