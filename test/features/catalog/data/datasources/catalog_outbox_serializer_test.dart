import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/features/catalog/data/datasources/catalog_outbox_serializer.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_type.dart';

import '../../../../support/catalog_fixtures.dart';
import '../../../../support/test_database.dart';

/// `CatalogOutboxSerializer` — the payload Phase 6 will read (ADR-0029).
///
/// Two things are checkable before Phase 6 exists: each payload carries every
/// column of its table, so a column forgotten here fails a test instead of
/// never reaching the remote copy (D6.8); and each value comes from its own
/// field. The entities are built with a different value in every field, so a
/// swapped mapping (`'createdAt': x.updatedAt`) fails too (PR #9 review, S3).
void main() {
  late AppDatabase db;

  setUp(() => db = openTestDatabase());
  tearDown(() => db.close());

  /// The table's columns as the payload names them: `created_at` → `createdAt`,
  /// and `line_2` → `line2` (PR #9 review, S8).
  Set<String> columnsOf(TableInfo<Table, Object?> table) => {
    for (final column in table.$columns)
      column.$name.replaceAllMapped(
        RegExp('_([a-z0-9])'),
        (match) => match.group(1)!.toUpperCase(),
      ),
  };

  final product = buildProduct(
    id: 'prod-9',
    name: 'Pisco Quebranta 700ml',
    categoryId: 'cat-9',
    currentStock: 7,
    reorderLevel: 3,
    averageCost: 2890,
    isReturnable: true,
    isChillable: false,
    isActive: false,
    pendingReview: true,
    createdByUserId: 'user-9',
    createdAt: 101,
    updatedAt: 102,
    deletedAt: 103,
  );
  final packaging = buildPackaging(
    id: 'pack-9',
    productId: 'prod-9',
    name: 'Caja x6',
    factor: 6,
    barcode: '7750000000099',
    price: 16500,
    chilledSurcharge: 50,
    type: PackagingType.sale,
    isDefault: false,
    isActive: false,
    createdAt: 201,
    updatedAt: 202,
    deletedAt: 203,
  );
  final category = buildCategory(
    id: 'cat-9',
    name: 'Piscos',
    sortOrder: 4,
    createdAt: 301,
    updatedAt: 302,
    deletedAt: 303,
  );
  final link = buildReturnableLink(
    id: 'link-9',
    packagingId: 'pack-9',
    returnableProductId: 'prod-crate',
    quantity: 12,
    createdAt: 401,
    updatedAt: 402,
    deletedAt: 403,
  );

  group('every column of its table', () {
    test('product', () {
      expect(
        CatalogOutboxSerializer.product(product).keys.toSet(),
        columnsOf(db.productsTable),
      );
    });

    test('packaging', () {
      expect(
        CatalogOutboxSerializer.packaging(packaging).keys.toSet(),
        columnsOf(db.packagingsTable),
      );
    });

    test('category', () {
      expect(
        CatalogOutboxSerializer.category(category).keys.toSet(),
        columnsOf(db.categoriesTable),
      );
    });

    test('returnableLink', () {
      expect(
        CatalogOutboxSerializer.returnableLink(link).keys.toSet(),
        columnsOf(db.packagingReturnablesTable),
      );
    });
  });

  group('each value from its own field', () {
    test('product', () {
      expect(CatalogOutboxSerializer.product(product), {
        'id': 'prod-9',
        'name': 'Pisco Quebranta 700ml',
        'categoryId': 'cat-9',
        'currentStock': 7,
        'reorderLevel': 3,
        'averageCost': 2890,
        'isReturnable': true,
        'isChillable': false,
        'isActive': false,
        'pendingReview': true,
        'createdByUserId': 'user-9',
        'createdAt': 101,
        'updatedAt': 102,
        'deletedAt': 103,
      });
    });

    test('packaging, with the type as `textEnum` stores it', () {
      expect(CatalogOutboxSerializer.packaging(packaging), {
        'id': 'pack-9',
        'productId': 'prod-9',
        'name': 'Caja x6',
        'factor': 6,
        'barcode': '7750000000099',
        'price': 16500,
        'chilledSurcharge': 50,
        'type': 'sale',
        'isDefault': false,
        'isActive': false,
        'createdAt': 201,
        'updatedAt': 202,
        'deletedAt': 203,
      });
    });

    test('category', () {
      expect(CatalogOutboxSerializer.category(category), {
        'id': 'cat-9',
        'name': 'Piscos',
        'sortOrder': 4,
        'createdAt': 301,
        'updatedAt': 302,
        'deletedAt': 303,
      });
    });

    test('returnableLink', () {
      expect(CatalogOutboxSerializer.returnableLink(link), {
        'id': 'link-9',
        'packagingId': 'pack-9',
        'returnableProductId': 'prod-crate',
        'quantity': 12,
        'createdAt': 401,
        'updatedAt': 402,
        'deletedAt': 403,
      });
    });
  });
}
