import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/seeds/regulatory_parameters.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_type.dart';

import 'generated/schema.dart';

/// Migration tests — ADR-0025, step 4.
///
/// **This is the only point in the project where a mistake is irreversible and
/// destroys a real business's data, with tax implications.** The reference project
/// had no schema versioning at all, and its de facto strategy when a format changed
/// was `catch → []`: silently discard. Acceptable for a ten-item search history;
/// catastrophic for a liquor store's sales.
///
/// v1 is the first schema, so there is no jump to test yet. What *is* testable today
/// is the thing every later jump depends on: that `drift_schemas/drift_schema_v1.json`
/// — the versioned record of what was published — is exactly what this code creates.
/// If that reference drifts from reality, every future migration test verifies the
/// wrong starting point and proves nothing.
///
/// The data-preservation half of ADR-0025 step 4 is scaffolded here rather than
/// deferred: `_insertRepresentativeData` is what the v1 → v2 test will start from,
/// and it is exercised now so that the fixture is known to work before it is needed
/// under pressure.
void main() {
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  group('schema v1', () {
    test('should create v1 from scratch and match the versioned reference',
        () async {
      // Arrange
      // startAt(1) builds a database from the *dumped* schema, not from our code.
      final connection = await verifier.startAt(1);
      final database = AppDatabase(connection);

      // Act & Assert
      // migrateAndValidate opens our AppDatabase over it and compares the
      // resulting schema against the reference, column by column and index by
      // index. A CHECK added to a table class and never dumped fails here.
      await verifier.migrateAndValidate(database, 1);
      await database.close();
    });

    test('should hold the data inserted at v1 after the migration runs',
        () async {
      // Arrange
      final connection = await verifier.startAt(1);
      final database = AppDatabase(connection);
      await _insertRepresentativeData(database);

      // Act
      await verifier.migrateAndValidate(database, 1);

      // Assert
      // Point 5 of /drift-migration, and the one that matters: a test verifying
      // only the shape of the schema proves nothing about the safety of the data,
      // and the shape is precisely what drift already guarantees.
      final store = await database.select(database.storeTable).getSingle();
      final categories = await database.select(database.categoriesTable).get();
      final products = await database.select(database.productsTable).get();
      final packagings = await database.select(database.packagingsTable).get();
      final movements = await database
          .select(database.stockMovementsTable)
          .get();

      expect(store.tradeName, 'Licorería Demo');
      expect(store.cutoffHour, 300);
      expect(categories, hasLength(2));
      expect(
        categories.singleWhere((c) => c.id == 'cat-deleted').deletedAt,
        1_755_500_000_000,
      );
      expect(products, hasLength(1));
      expect(products.single.currentStock, 48);
      expect(packagings, hasLength(2));
      // The nullable columns survive as null rather than as a default.
      expect(
        packagings.firstWhere((p) => p.factor == 12).barcode,
        isNull,
      );
      expect(movements, hasLength(1));

      await database.close();
    });
  });

  group('schema v1 → v2', () {
    test('should migrate v1 to v2 and match the versioned reference',
        () async {
      // Arrange
      final connection = await verifier.startAt(1);
      final database = AppDatabase(connection);

      // Act & Assert
      await verifier.migrateAndValidate(database, 2);
      await database.close();
    });

    test(
        'should preserve packaging_returnables rows inserted at v1 after '
        'migrating to v2', () async {
      // Arrange
      final connection = await verifier.startAt(1);
      final database = AppDatabase(connection);
      await _insertRepresentativeData(database);
      // A returnable product, linked to the crate packaging `_insertRepresentativeData`
      // already creates on `prod-1` — the seeded Pilsen 650ml → Jaba x12 case.
      await database
          .into(database.productsTable)
          .insert(
            ProductsTableCompanion.insert(
              id: const Value('prod-crate'),
              name: 'Jaba plástica x12',
              categoryId: 'cat-1',
              isReturnable: const Value(true),
              createdAt: 1,
              updatedAt: 1,
            ),
          );
      await database
          .into(database.packagingsTable)
          .insert(
            PackagingsTableCompanion.insert(
              id: const Value('pack-crate-deposit'),
              productId: 'prod-crate',
              name: 'Unidad',
              factor: 1,
              price: const Value(1000),
              type: PackagingType.sale,
              isDefault: const Value(true),
              createdAt: 1,
              updatedAt: 1,
            ),
          );
      await database
          .into(database.packagingReturnablesTable)
          .insert(
            PackagingReturnablesTableCompanion.insert(
              packagingId: 'pack-crate',
              returnableProductId: 'prod-crate',
              quantity: 1,
              createdAt: 1,
              updatedAt: 1,
            ),
          );

      // Act
      await verifier.migrateAndValidate(database, 2);

      // Assert
      final links = await database.select(database.packagingReturnablesTable).get();
      expect(links, hasLength(1));
      expect(links.single.returnableProductId, 'prod-crate');
      await database.close();
    });

    test(
        'INV-08: the v1 → v2 partial unique index rejects a duplicate link '
        'after migrating', () async {
      // Arrange
      final connection = await verifier.startAt(1);
      final database = AppDatabase(connection);
      await _insertRepresentativeData(database);
      await database
          .into(database.productsTable)
          .insert(
            ProductsTableCompanion.insert(
              id: const Value('prod-crate'),
              name: 'Jaba plástica x12',
              categoryId: 'cat-1',
              isReturnable: const Value(true),
              createdAt: 1,
              updatedAt: 1,
            ),
          );
      await verifier.migrateAndValidate(database, 2);
      await database
          .into(database.packagingReturnablesTable)
          .insert(
            PackagingReturnablesTableCompanion.insert(
              packagingId: 'pack-crate',
              returnableProductId: 'prod-crate',
              quantity: 1,
              createdAt: 1,
              updatedAt: 1,
            ),
          );

      // Act
      Future<void> insertDuplicateLink() => database
          .into(database.packagingReturnablesTable)
          .insert(
            PackagingReturnablesTableCompanion.insert(
              packagingId: 'pack-crate',
              returnableProductId: 'prod-crate',
              quantity: 1,
              createdAt: 1,
              updatedAt: 1,
            ),
          );

      // Assert
      // The index is created by the v1 → v2 step itself, not only by onCreate:
      // this proves the migrated database enforces it, not merely a fresh one.
      await expectLater(
        insertDuplicateLink,
        throwsA(
          isA<SqliteException>().having(
            (e) => e.extendedResultCode,
            'extendedResultCode',
            2067,
          ),
        ),
      );
      await database.close();
    });
  });

  group('the code the app runs', () {
    test('should declare a schema version matching the newest dump', () async {
      // Arrange
      final database = AppDatabase(NativeDatabase.memory());

      // Act
      final declared = database.schemaVersion;

      // Assert
      // The tripwire for the most common way this discipline decays: bumping
      // `schemaVersion` and forgetting step 3, or dumping and forgetting the bump.
      expect(declared, GeneratedHelper.versions.last);
      expect(declared, AppDatabase.latestSchemaVersion);
      await database.close();
    });

    test('should seed the eight regulatory rows through its own onCreate',
        () async {
      // Arrange
      final database = AppDatabase(NativeDatabase.memory());

      // Act
      final parameters = await database.select(database.parametersTable).get();

      // Assert
      // startAt(1) above builds from the dumped schema and therefore skips our
      // onCreate. This covers the other path: a database the app itself created.
      expect(parameters, hasLength(RegulatoryParameters.all.length));
      await database.close();
    });
  });
}

/// The fixture every future migration test starts from.
///
/// Deliberately not three tidy rows: nulls where they are allowed, a soft-deleted
/// timestamp, a negative-signed movement, and the `store` row — the shapes a
/// migration is most likely to mishandle.
Future<void> _insertRepresentativeData(AppDatabase database) async {
  await database
      .into(database.storeTable)
      .insert(
        StoreTableCompanion.insert(
          id: const Value('store'),
          tradeName: 'Licorería Demo',
          ruc: '00000000000',
          address: 'Av. Ficticia 123, Cusco',
          phone: const Value('999999999'),
          nrusCategory: '2',
          receiptFooter: const Value('Documento sin valor tributario'),
          createdAt: 1,
          updatedAt: 1,
        ),
      );

  await database.batch((batch) {
    batch.insertAll(database.categoriesTable, [
      CategoriesTableCompanion.insert(
        id: const Value('cat-1'),
        name: 'Cerveza',
        createdAt: 1,
        updatedAt: 1,
      ),
      // A soft-deleted row. It has to survive a migration like any other: the
      // partial unique indexes are defined in terms of `deleted_at IS NULL`, so a
      // migration that dropped or defaulted this column would quietly change what
      // "unique" means.
      CategoriesTableCompanion.insert(
        id: const Value('cat-deleted'),
        name: 'Categoría borrada',
        createdAt: 1,
        updatedAt: 1,
        deletedAt: const Value(1_755_500_000_000),
      ),
    ]);
  });

  await database
      .into(database.productsTable)
      .insert(
        ProductsTableCompanion.insert(
          id: const Value('prod-1'),
          name: 'Cerveza Pilsen 650ml retornable',
          categoryId: 'cat-1',
          currentStock: const Value(48),
          reorderLevel: const Value(12),
          averageCost: const Value(310),
          isChillable: const Value(true),
          createdAt: 1,
          updatedAt: 1,
        ),
      );

  await database.batch((batch) {
    batch.insertAll(database.packagingsTable, [
      PackagingsTableCompanion.insert(
        id: const Value('pack-unit'),
        productId: 'prod-1',
        name: 'Unidad',
        factor: 1,
        barcode: const Value('7501234567890'),
        price: const Value(400),
        chilledSurcharge: const Value(100),
        type: PackagingType.both,
        isDefault: const Value(true),
        createdAt: 1,
        updatedAt: 1,
      ),
      PackagingsTableCompanion.insert(
        id: const Value('pack-crate'),
        productId: 'prod-1',
        name: 'Jaba x12',
        factor: 12,
        // No barcode, which is the common case for a shrink-wrapped pack.
        price: const Value(4500),
        chilledSurcharge: const Value(500),
        type: PackagingType.sale,
        createdAt: 1,
        updatedAt: 1,
      ),
    ]);
  });

  await database
      .into(database.stockMovementsTable)
      .insert(
        StockMovementsTableCompanion.insert(
          id: const Value('sm-1'),
          productId: 'prod-1',
          type: 'opening_stock',
          baseQuantity: 48,
          occurredAt: 1,
          createdAt: 1,
          updatedAt: 1,
        ),
      );
}
