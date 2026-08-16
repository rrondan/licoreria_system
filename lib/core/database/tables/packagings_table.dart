import 'package:drift/drift.dart';
import 'package:licoreria_system/core/database/table_mixins.dart';
import 'package:licoreria_system/core/database/tables/products_table.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_type.dart';

/// How a product is bought and sold. Price and chilled surcharge live here.
///
/// This table carries three of the four partial unique indexes in the schema, and
/// they are the reason `04-invariants.md` exists as a separate document: each one
/// expresses a rule that no row `CHECK` could reach, because each involves *other
/// rows*.
///
/// - **INV-01** — at most one default packaging per active product. "At least one"
///   needs code, and that code is Phase 1: when the default is deactivated, another
///   is promoted.
/// - **INV-03** — no two active packagings of a product share a factor. Two
///   `Jaba x12` rows would make "scan and add a crate" ambiguous.
/// - **INV-04** — a barcode identifies exactly one live packaging, upholding BR-04:
///   a scan can never return two matches. Nulls are exempt, and deliberately so —
///   most shrink-wrapped packs have no barcode of their own (BR-03), so the index
///   has to allow many of them.
///
/// Every one of the three excludes soft-deleted rows, because a deleted packaging
/// must not reserve a barcode or a factor forever.
@UseRowClass(Packaging, generateInsertable: true)
@TableIndex.sql('''
  CREATE UNIQUE INDEX idx_packaging_default
    ON packagings(product_id)
    WHERE is_default = 1 AND is_active = 1 AND deleted_at IS NULL;
''')
@TableIndex.sql('''
  CREATE UNIQUE INDEX idx_packaging_factor
    ON packagings(product_id, factor)
    WHERE is_active = 1 AND deleted_at IS NULL;
''')
@TableIndex.sql('''
  CREATE UNIQUE INDEX idx_packaging_barcode
    ON packagings(barcode)
    WHERE barcode IS NOT NULL AND deleted_at IS NULL;
''')
@TableIndex(name: 'idx_packaging_product', columns: {#productId})
class PackagingsTable extends Table with AuditedTable {
  @override
  String get tableName => 'packagings';

  TextColumn get productId => text().references(ProductsTable, #id)();

  TextColumn get name => text()();

  IntColumn get factor =>
      integer().check(factor.isBiggerOrEqualValue(1))();

  TextColumn get barcode => text().nullable()();

  IntColumn get price => integer().nullable()();

  IntColumn get chilledSurcharge => integer().nullable()();

  /// `textEnum` rather than a converter: the three Dart names are already the three
  /// strings in the database (`lexicon.md` §13), so no translation is needed. The
  /// `CHECK` is what stops a fourth value arriving from anywhere else.
  TextColumn get type => textEnum<PackagingType>()();

  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();

  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  @override
  List<String> get customConstraints => const [
    // INV-09 — price is mandatory if the packaging can be sold.
    "CHECK (type = 'purchase' OR price IS NOT NULL)",
    // The enum's closed set. Written here rather than as a column check so that
    // both of this table's row rules read together.
    "CHECK (type IN ('purchase', 'sale', 'both'))",
  ];
}
