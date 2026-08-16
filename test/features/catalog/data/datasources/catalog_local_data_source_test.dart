import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/seeds/demo_seed.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/catalog/data/datasources/catalog_local_data_source.dart';
import 'package:licoreria_system/features/catalog/domain/entities/category.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_type.dart';

import '../../../../support/catalog_fixtures.dart';
import '../../../../support/test_database.dart';

/// The catalog datasource, against a real in-memory database.
///
/// Not a mock: the query joins two tables, filters on soft deletion, and relies on a
/// partial unique index for its most important guarantee. Testing that against a
/// double would test the double.
void main() {
  late AppDatabase db;
  late CatalogLocalDataSource dataSource;

  setUp(() async {
    db = openTestDatabase();
    dataSource = CatalogLocalDataSource(db);
    await db.into(db.categoriesTable).insert(
      const Category(
        id: 'cat-1',
        name: 'Cerveza',
        sortOrder: 0,
        createdAt: 1,
        updatedAt: 1,
        deletedAt: null,
      ).toInsertable(),
    );
  });

  tearDown(() => db.close());

  group('watchCatalog', () {
    test('should emit a product with its packagings', () async {
      // Arrange
      await db.into(db.productsTable).insert(buildProduct().toInsertable());
      await db.into(db.packagingsTable).insert(
        buildPackaging(id: 'p1', factor: 1).toInsertable(),
      );
      await db.into(db.packagingsTable).insert(
        buildPackaging(
          id: 'p2',
          factor: 12,
          name: 'Jaba x12',
          barcode: null,
          price: 4500,
          isDefault: false,
        ).toInsertable(),
      );

      // Act
      final entries = await dataSource.watchCatalog().first;

      // Assert
      expect(entries, hasLength(1));
      expect(entries.single.product.name, buildProduct().name);
      expect(entries.single.packagings, hasLength(2));
    });

    test('should order packagings by factor so the unit comes first', () async {
      // Arrange
      await db.into(db.productsTable).insert(buildProduct().toInsertable());
      await db.into(db.packagingsTable).insert(
        buildPackaging(id: 'p2', factor: 12, barcode: null, isDefault: false)
            .toInsertable(),
      );
      await db.into(db.packagingsTable).insert(
        buildPackaging(id: 'p1', factor: 1).toInsertable(),
      );

      // Act
      final entries = await dataSource.watchCatalog().first;

      // Assert
      // `Unidad` before `Jaba x12` is how she reads a price list, and ordering in
      // SQL rather than in Dart keeps one source of truth for it.
      expect(entries.single.packagings.map((p) => p.factor), [1, 12]);
    });

    test('should exclude soft-deleted products and packagings', () async {
      // Arrange
      await db.into(db.productsTable).insert(buildProduct().toInsertable());
      await db.into(db.productsTable).insert(
        buildProduct(id: 'prod-gone', name: 'Borrado', deletedAt: 99)
            .toInsertable(),
      );
      await db.into(db.packagingsTable).insert(
        buildPackaging(id: 'p1', factor: 1).toInsertable(),
      );
      await db.into(db.packagingsTable).insert(
        buildPackaging(
          id: 'p2',
          factor: 12,
          barcode: null,
          isDefault: false,
          deletedAt: 99,
        ).toInsertable(),
      );

      // Act
      final entries = await dataSource.watchCatalog().first;

      // Assert
      // No business query reads a row with a non-null deletedAt.
      expect(entries, hasLength(1));
      expect(entries.single.packagings, hasLength(1));
    });

    test('should keep an inactive product visible', () async {
      // Arrange
      await db.into(db.productsTable).insert(
        buildProduct(isActive: false).toInsertable(),
      );
      await db.into(db.packagingsTable).insert(
        buildPackaging(id: 'p1', factor: 1).toInsertable(),
      );

      // Act
      final entries = await dataSource.watchCatalog().first;

      // Assert
      // Inactive hides a product from the POS grid, not from the catalog. She has
      // to be able to see and reactivate it.
      expect(entries, hasLength(1));
      expect(entries.single.product.isActive, isFalse);
    });

    test('should keep a product with no packagings rather than hide it',
        () async {
      // Arrange
      await db.into(db.productsTable).insert(buildProduct().toInsertable());

      // Act
      final entries = await dataSource.watchCatalog().first;

      // Assert
      // INV-02 says this cannot exist, and its enforcing code is Phase 1. A read
      // path that hid broken data is how broken data survives — hence the outer
      // join.
      expect(entries, hasLength(1));
      expect(entries.single.packagings, isEmpty);
    });

    test('should re-emit when a packaging price changes', () async {
      // Arrange
      await db.into(db.productsTable).insert(buildProduct().toInsertable());
      await db.into(db.packagingsTable).insert(
        buildPackaging(id: 'p1', factor: 1).toInsertable(),
      );
      final emissions = dataSource.watchCatalog().take(2).toList();

      // Act
      await db.update(db.packagingsTable).replace(
        buildPackaging(id: 'p1', factor: 1, price: 450).toInsertable(),
      );

      // Assert
      // The reason the query is a join rather than a watch on `products`: a price
      // change is a packaging change, and the screen shows prices.
      final result = await emissions;
      expect(result.first.single.packagings.single.price, 400);
      expect(result.last.single.packagings.single.price, 450);
    });
  });

  group('findByBarcode', () {
    setUp(() async {
      await db.into(db.productsTable).insert(buildProduct().toInsertable());
      await db.into(db.packagingsTable).insert(
        buildPackaging(id: 'p1', factor: 1, barcode: '7750182001019')
            .toInsertable(),
      );
      await db.into(db.packagingsTable).insert(
        buildPackaging(
          id: 'p2',
          factor: 12,
          name: 'Jaba x12',
          barcode: null,
          price: 4500,
          isDefault: false,
        ).toInsertable(),
      );
    });

    test('BR-04: should return the product owning the matching packaging',
        () async {
      // Arrange & Act
      final entry = await dataSource.findByBarcode('7750182001019');

      // Assert
      expect(entry, isNotNull);
      expect(entry!.product.id, 'prod-1');
      // The whole aggregate comes back, not just the matched packaging: the screen
      // shows the product, and Phase 2's cart will need the siblings anyway.
      expect(entry.packagings, hasLength(2));
    });

    test('should return null when nothing matches', () async {
      // Arrange & Act
      final entry = await dataSource.findByBarcode('0000000000000');

      // Assert
      // Not found is a normal outcome, not a failure. BR-93 turns it into an offer
      // to create the product — in Phase 1.
      expect(entry, isNull);
    });

    test('should ignore a soft-deleted packaging holding the same barcode',
        () async {
      // Arrange
      await db.into(db.packagingsTable).insert(
        buildPackaging(
          id: 'p3',
          factor: 6,
          barcode: '9990000000001',
          isDefault: false,
          deletedAt: 99,
        ).toInsertable(),
      );

      // Act
      final entry = await dataSource.findByBarcode('9990000000001');

      // Assert
      // The index enforcing INV-04 also excludes deleted rows, so a deleted
      // packaging releases its barcode. A query that still saw it would report a
      // duplicate the schema deliberately allows.
      expect(entry, isNull);
    });

    test('should match a barcode on a non-default packaging', () async {
      // Arrange
      await db.into(db.packagingsTable).insert(
        buildPackaging(
          id: 'p4',
          factor: 6,
          name: 'Six-pack',
          barcode: '7750182002023',
          price: 2000,
          isDefault: false,
          type: PackagingType.sale,
        ).toInsertable(),
      );

      // Act
      final entry = await dataSource.findByBarcode('7750182002023');

      // Assert
      expect(entry, isNotNull);
      expect(entry!.product.id, 'prod-1');
    });

    test('should translate a database failure into an AppError', () async {
      // Arrange
      await db.close();

      // Act
      Future<void> lookupOnClosedDatabase() =>
          dataSource.findByBarcode('7750182001019');

      // Assert
      // The point of extending BaseLocalDataSource: whatever goes wrong arrives as
      // an AppError rather than as a drift exception the repository would have to
      // know about.
      await expectLater(lookupOnClosedDatabase, throwsA(isA<AppError>()));

      // Reopened so tearDown has something to close.
      db = openTestDatabase();
    });
  });

  group('against the demo seed', () {
    test('should return the twelve seeded products with their packagings',
        () async {
      // Arrange
      await db.close();
      db = openTestDatabase();
      dataSource = CatalogLocalDataSource(db);
      await DemoSeed.apply(db);

      // Act
      final entries = await dataSource.watchCatalog().first;

      // Assert
      // The realistic case, and the one that catches an ordering or grouping bug
      // that three hand-built rows would not.
      expect(entries, hasLength(12));
      expect(
        entries.every((entry) => entry.packagings.isNotEmpty),
        isTrue,
      );
      expect(
        entries.map((entry) => entry.product.name).toList(),
        orderedEquals(
          entries.map((entry) => entry.product.name).toList()..sort(),
        ),
      );
    });

    test('should find the seeded Pilsen by its unit barcode', () async {
      // Arrange
      await db.close();
      db = openTestDatabase();
      dataSource = CatalogLocalDataSource(db);
      await DemoSeed.apply(db);

      // Act
      final entry = await dataSource.findByBarcode('7750182001019');

      // Assert
      expect(entry, isNotNull);
      expect(entry!.product.name, 'Cerveza Pilsen 650ml retornable');
      // Its crate has no barcode of its own, which is the common case (BR-03).
      expect(
        entry.packagings.firstWhere((p) => p.factor == 12).barcode,
        isNull,
      );
    });
  });
}
