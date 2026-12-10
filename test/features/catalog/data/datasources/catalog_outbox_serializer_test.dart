import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/features/catalog/data/datasources/catalog_outbox_serializer.dart';

import '../../../../support/catalog_fixtures.dart';
import '../../../../support/test_database.dart';

/// `CatalogOutboxSerializer` — the payload Phase 6 will read (ADR-0029).
///
/// The one thing checkable before Phase 6 exists: each payload carries every
/// column of its table, so a column added to a table and forgotten here fails a
/// test instead of never reaching the remote copy (D6.8).
void main() {
  late AppDatabase db;

  setUp(() => db = openTestDatabase());
  tearDown(() => db.close());

  /// The table's columns as the payload names them: `created_at` → `createdAt`.
  Set<String> columnsOf(TableInfo<Table, Object?> table) => {
    for (final column in table.$columns)
      column.$name.replaceAllMapped(
        RegExp('_([a-z])'),
        (match) => match.group(1)!.toUpperCase(),
      ),
  };

  test('product should carry every column of products', () {
    expect(
      CatalogOutboxSerializer.product(buildProduct()).keys.toSet(),
      columnsOf(db.productsTable),
    );
  });

  test('packaging should carry every column of packagings', () {
    expect(
      CatalogOutboxSerializer.packaging(buildPackaging()).keys.toSet(),
      columnsOf(db.packagingsTable),
    );
  });

  test('category should carry every column of categories', () {
    expect(
      CatalogOutboxSerializer.category(buildCategory()).keys.toSet(),
      columnsOf(db.categoriesTable),
    );
  });

  test('returnableLink should carry every column of packaging_returnables', () {
    expect(
      CatalogOutboxSerializer.returnableLink(buildReturnableLink()).keys
          .toSet(),
      columnsOf(db.packagingReturnablesTable),
    );
  });

  test('should store an enum by its name, as the column does', () {
    expect(
      CatalogOutboxSerializer.packaging(buildPackaging())['type'],
      buildPackaging().type.name,
    );
  });
}
