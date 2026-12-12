import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart' show SqliteException;
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/features/catalog/domain/entities/category.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_type.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product.dart';

import '../../support/test_database.dart';

/// The Phase 0 invariants, exercised against a real database.
///
/// `04-invariants.md` is explicit that **an invariant with no test is not
/// implemented, even if the code happens to respect it today**, and that every test
/// names its `INV-XX` in the description. This file is that, for the invariants whose
/// mechanism is declarative — a row `CHECK` or a partial unique index.
///
/// The point is not that the constraint exists in a table class; `app_database_test`
/// already reads that back from `sqlite_master`. The point is that an insert which
/// violates it is **rejected**, which is the only claim that matters at the counter.
///
/// The extended result codes asserted below are the ones `BaseLocalDataSource` maps
/// to `AppError.persistence`: 2067 for `UNIQUE`, 275 for `CHECK`, 787 for
/// `FOREIGN KEY`.
void main() {
  late AppDatabase db;

  setUp(() async {
    db = openTestDatabase();
    await db.into(db.categoriesTable).insert(_category.toInsertable());
    await db.into(db.productsTable).insert(_chillableProduct.toInsertable());
  });

  tearDown(() => db.close());

  group('catalog invariants', () {
    test('INV-01: cannot mark two default packagings for the same product', () async {
      // Arrange
      await db
          .into(db.packagingsTable)
          .insert(
            _packaging(id: 'p1', factor: 1, isDefault: true).toInsertable(),
          );

      // Act
      Future<void> insertSecondDefault() => db
          .into(db.packagingsTable)
          .insert(
            _packaging(id: 'p2', factor: 12, isDefault: true).toInsertable(),
          );

      // Assert
      // A partial unique index on product_id restricted to the default, active,
      // live rows. "At most one" is what the index guarantees; "at least one"
      // needs code and is Phase 1.
      await expectLater(
        insertSecondDefault,
        throwsA(
          isA<SqliteException>().having(
            (e) => e.extendedResultCode,
            'extendedResultCode',
            2067,
          ),
        ),
      );
    });

    test('INV-01: allows a second default once the first is deactivated', () async {
      // Arrange
      await db
          .into(db.packagingsTable)
          .insert(
            _packaging(
              id: 'p1',
              factor: 1,
              isDefault: true,
              isActive: false,
            ).toInsertable(),
          );

      // Act
      await db
          .into(db.packagingsTable)
          .insert(
            _packaging(id: 'p2', factor: 12, isDefault: true).toInsertable(),
          );

      // Assert
      // The index carries `is_active = 1`, so a deactivated packaging does not
      // reserve the default slot forever. This is the half of the promotion rule
      // the schema can keep on its own.
      final rows = await db.select(db.packagingsTable).get();
      expect(rows, hasLength(2));
    });

    test(
      'INV-03: rejects a second active packaging with the same factor',
      () async {
        // Arrange
        await db
            .into(db.packagingsTable)
            .insert(_packaging(id: 'p1', factor: 12).toInsertable());

        // Act
        Future<void> insertDuplicateFactor() => db
            .into(db.packagingsTable)
            .insert(_packaging(id: 'p2', factor: 12).toInsertable());

        // Assert
        // Two `Jaba x12` rows would make "scan and add a crate" ambiguous, and the
        // ambiguity would only show at the counter.
        await expectLater(
          insertDuplicateFactor,
          throwsA(isA<SqliteException>()),
        );
      },
    );

    test(
      'INV-03: allows the same factor once the first packaging is deleted',
      () async {
        // Arrange
        await db
            .into(db.packagingsTable)
            .insert(
              _packaging(
                id: 'p1',
                factor: 12,
                deletedAt: 1_755_500_000_000,
              ).toInsertable(),
            );

        // Act
        await db
            .into(db.packagingsTable)
            .insert(_packaging(id: 'p2', factor: 12).toInsertable());

        // Assert
        // Soft deletion has to actually free the slot, or the shopkeeper can never
        // recreate a packaging she deleted by mistake.
        expect(await db.select(db.packagingsTable).get(), hasLength(2));
      },
    );

    test('INV-04: rejects a duplicate barcode', () async {
      // Arrange
      await db
          .into(db.packagingsTable)
          .insert(
            _packaging(
              id: 'p1',
              factor: 1,
              barcode: '7501234567890',
            ).toInsertable(),
          );

      // Act
      Future<void> insertDuplicateBarcode() => db
          .into(db.packagingsTable)
          .insert(
            _packaging(
              id: 'p2',
              factor: 12,
              barcode: '7501234567890',
            ).toInsertable(),
          );

      // Assert
      // Upholds BR-04: scanning a barcode can never return two packagings. If it
      // could, the POS would have to guess, and BR-04 says a data error is
      // reported rather than resolved by picking the first match.
      await expectLater(
        insertDuplicateBarcode,
        throwsA(
          isA<SqliteException>().having(
            (e) => e.extendedResultCode,
            'extendedResultCode',
            2067,
          ),
        ),
      );
    });

    test('INV-04: allows several packagings with a null barcode', () async {
      // Arrange & Act
      await db
          .into(db.packagingsTable)
          .insert(_packaging(id: 'p1', factor: 1).toInsertable());
      await db
          .into(db.packagingsTable)
          .insert(_packaging(id: 'p2', factor: 12).toInsertable());
      await db
          .into(db.packagingsTable)
          .insert(_packaging(id: 'p3', factor: 15).toInsertable());

      // Assert
      // Most shrink-wrapped packs the store receives carry no barcode of their
      // own (BR-03). A unique index that treated nulls as equal would make the
      // common case impossible.
      expect(await db.select(db.packagingsTable).get(), hasLength(3));
    });

    test('INV-06: rejects a returnable with is_chillable = 1', () async {
      // Arrange & Act
      Future<void> insertChillableReturnable() => db
          .into(db.productsTable)
          .insert(
            const Product(
              id: 'prod-bad',
              name: 'Botella retornable helada',
              categoryId: 'cat-1',
              currentStock: 0,
              reorderLevel: 0,
              averageCost: 0,
              isReturnable: true,
              isChillable: true,
              isActive: true,
              pendingReview: false,
              createdByUserId: null,
              createdAt: 1,
              updatedAt: 1,
              deletedAt: null,
            ).toInsertable(),
          );

      // Assert
      // A bottle with a deposit is not sold cold. The combination is a data error
      // with a price attached, and it is the only catalog invariant a row CHECK
      // can reach.
      await expectLater(
        insertChillableReturnable,
        throwsA(
          isA<SqliteException>().having(
            (e) => e.extendedResultCode,
            'extendedResultCode',
            275,
          ),
        ),
      );
    });

    test('INV-09: rejects a sale packaging without a price', () async {
      // Arrange & Act
      Future<void> insertPricelessSalePackaging() => db
          .into(db.packagingsTable)
          .insert(_packaging(id: 'p1', factor: 1, price: null).toInsertable());

      // Assert
      await expectLater(
        insertPricelessSalePackaging,
        throwsA(
          isA<SqliteException>().having(
            (e) => e.extendedResultCode,
            'extendedResultCode',
            275,
          ),
        ),
      );
    });

    test('INV-09: accepts a purchase-only packaging without a price', () async {
      // Arrange & Act
      await db
          .into(db.packagingsTable)
          .insert(
            _packaging(
              id: 'p1',
              factor: 24,
              price: null,
              type: PackagingType.purchase,
            ).toInsertable(),
          );

      // Assert
      // A `Caja x24` the supplier delivers and the store breaks open never gets
      // sold as a box, so it has no price to give.
      final read = await db.select(db.packagingsTable).getSingle();
      expect(read.price, isNull);
      expect(read.type, PackagingType.purchase);
    });

    test('INV-20: rejects a negative average cost', () async {
      // Arrange & Act
      Future<void> insertNegativeCost() => db
          .into(db.productsTable)
          .insert(
            const Product(
              id: 'prod-negative-cost',
              name: 'Producto con costo negativo',
              categoryId: 'cat-1',
              currentStock: 0,
              reorderLevel: 0,
              averageCost: -1,
              isReturnable: false,
              isChillable: false,
              isActive: true,
              pendingReview: false,
              createdByUserId: null,
              createdAt: 1,
              updatedAt: 1,
              deletedAt: null,
            ).toInsertable(),
          );

      // Assert
      // Its named test belongs to Phase 4, where the weighted-average branch that
      // could produce one gets written (BR-61). The constraint is here from v1
      // because a CHECK added later would mean a migration.
      await expectLater(insertNegativeCost, throwsA(isA<SqliteException>()));
    });
  });

  group('inventory invariants', () {
    test('INV-21: accepts a null reference_type', () async {
      // Arrange & Act
      // A shrinkage has no sale or purchase behind it, so its reference is null.
      await db
          .into(db.stockMovementsTable)
          .insert(
            StockMovementsTableCompanion.insert(
              productId: 'prod-1',
              type: 'shrinkage',
              baseQuantity: -2,
              reason: const Value('Se rompieron dos botellas'),
              occurredAt: 1,
              createdAt: 1,
              updatedAt: 1,
            ),
          );

      // Assert
      // Written as `IS NULL OR ... IN (...)` rather than relying on the CHECK
      // evaluating to UNKNOWN: `x IN (NULL)` is never true in SQL, and depending
      // on three-valued logic for something this load-bearing is how a schema
      // acquires a rule nobody can explain.
      final read = await db.select(db.stockMovementsTable).getSingle();
      expect(read.referenceType, isNull);
    });

    test('INV-21: rejects a reference_type outside the list', () async {
      // Arrange & Act
      Future<void> insertUnknownReference() => db
          .into(db.stockMovementsTable)
          .insert(
            StockMovementsTableCompanion.insert(
              productId: 'prod-1',
              type: 'purchase',
              baseQuantity: 12,
              referenceType: const Value('transfer'),
              referenceId: const Value('whatever'),
              occurredAt: 1,
              createdAt: 1,
              updatedAt: 1,
            ),
          );

      // Assert
      await expectLater(
        insertUnknownReference,
        throwsA(isA<SqliteException>()),
      );
    });

    test('INV-19: rejects shrinkage without a reason', () async {
      // Arrange & Act
      Future<void> insertReasonlessShrinkage() => db
          .into(db.stockMovementsTable)
          .insert(
            StockMovementsTableCompanion.insert(
              productId: 'prod-1',
              type: 'shrinkage',
              baseQuantity: -2,
              occurredAt: 1,
              createdAt: 1,
              updatedAt: 1,
            ),
          );

      // Assert
      // Its named test belongs to Phase 4. The constraint is here from v1 because
      // these four types are how stock is reduced without a sale, and therefore
      // how a shortfall would be covered — BR-62 requires a written reason and the
      // schema is where that stops being optional.
      await expectLater(
        insertReasonlessShrinkage,
        throwsA(isA<SqliteException>()),
      );
    });
  });

  group('packaging_returnables invariants', () {
    setUp(() async {
      // A returnable product with its deposit packaging (BR-30), and a sellable
      // packaging on the main product that will link to it.
      await db.into(db.productsTable).insert(_returnableProduct.toInsertable());
      await db
          .into(db.packagingsTable)
          .insert(
            _packaging(
              id: 'p-crate',
              productId: 'prod-1',
              factor: 12,
            ).toInsertable(),
          );
      await db
          .into(db.packagingsTable)
          .insert(
            _packaging(
              id: 'p-deposit',
              productId: 'prod-returnable',
              factor: 1,
            ).toInsertable(),
          );
    });

    test('INV-08: rejects the same returnable twice in one packaging', () async {
      // Arrange
      await db
          .into(db.packagingReturnablesTable)
          .insert(
            PackagingReturnablesTableCompanion.insert(
              packagingId: 'p-crate',
              returnableProductId: 'prod-returnable',
              quantity: 12,
              createdAt: 1,
              updatedAt: 1,
            ),
          );

      // Act
      Future<void> insertDuplicateLink() => db
          .into(db.packagingReturnablesTable)
          .insert(
            PackagingReturnablesTableCompanion.insert(
              packagingId: 'p-crate',
              returnableProductId: 'prod-returnable',
              quantity: 1,
              createdAt: 1,
              updatedAt: 1,
            ),
          );

      // Assert
      // The second clause of INV-08, enforced by the partial unique index added
      // at schemaVersion 2. The first clause — that the referenced product is
      // actually a returnable — stays in the repository, because it looks at
      // another table.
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
    });

    test(
      'INV-08: allows the same returnable again once the link is deleted',
      () async {
        // Arrange
        await db
            .into(db.packagingReturnablesTable)
            .insert(
              PackagingReturnablesTableCompanion.insert(
                packagingId: 'p-crate',
                returnableProductId: 'prod-returnable',
                quantity: 12,
                deletedAt: const Value(1_755_500_000_000),
                createdAt: 1,
                updatedAt: 1,
              ),
            );

        // Act
        await db
            .into(db.packagingReturnablesTable)
            .insert(
              PackagingReturnablesTableCompanion.insert(
                packagingId: 'p-crate',
                returnableProductId: 'prod-returnable',
                quantity: 12,
                createdAt: 1,
                updatedAt: 1,
              ),
            );

        // Assert
        // A soft-deleted link must not reserve the combination forever, consistent
        // with every other partial unique index in the schema.
        expect(
          await db.select(db.packagingReturnablesTable).get(),
          hasLength(2),
        );
      },
    );
  });

  group('referential integrity', () {
    test('should reject a packaging pointing at a product that does not exist', () async {
      // Arrange & Act
      Future<void> insertOrphan() => db
          .into(db.packagingsTable)
          .insert(
            _packaging(id: 'p1', factor: 1, productId: 'ghost').toInsertable(),
          );

      // Assert
      // Only meaningful because `PRAGMA foreign_keys = ON` runs on every
      // connection. SQLite defaults it off, and without it every `references()`
      // in the schema would be a comment.
      await expectLater(
        insertOrphan,
        throwsA(
          isA<SqliteException>().having(
            (e) => e.extendedResultCode,
            'extendedResultCode',
            787,
          ),
        ),
      );
    });
  });
}

const Category _category = Category(
  id: 'cat-1',
  name: 'Cerveza',
  sortOrder: 0,
  createdAt: 1,
  updatedAt: 1,
  deletedAt: null,
);

const Product _chillableProduct = Product(
  id: 'prod-1',
  name: 'Cerveza Pilsen 650ml retornable',
  categoryId: 'cat-1',
  currentStock: 0,
  reorderLevel: 0,
  averageCost: 0,
  isReturnable: false,
  isChillable: true,
  isActive: true,
  pendingReview: false,
  createdByUserId: null,
  createdAt: 1,
  updatedAt: 1,
  deletedAt: null,
);

const Product _returnableProduct = Product(
  id: 'prod-returnable',
  name: 'Jaba plástica x12',
  categoryId: 'cat-1',
  currentStock: 0,
  reorderLevel: 0,
  averageCost: 0,
  isReturnable: true,
  isChillable: false,
  isActive: true,
  pendingReview: false,
  createdByUserId: null,
  createdAt: 1,
  updatedAt: 1,
  deletedAt: null,
);

Packaging _packaging({
  required String id,
  required int factor,
  String productId = 'prod-1',
  String? barcode,
  int? price = 4500,
  PackagingType type = PackagingType.sale,
  bool isDefault = false,
  bool isActive = true,
  int? deletedAt,
}) => Packaging(
  id: id,
  productId: productId,
  name: 'Presentación $factor',
  factor: factor,
  barcode: barcode,
  price: price,
  chilledSurcharge: null,
  type: type,
  isDefault: isDefault,
  isActive: isActive,
  createdAt: 1,
  updatedAt: 1,
  deletedAt: deletedAt,
);
