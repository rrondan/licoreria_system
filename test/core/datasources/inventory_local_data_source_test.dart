import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/datasources/inventory_local_data_source.dart';
import 'package:licoreria_system/features/catalog/domain/entities/category.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product.dart';

import '../../support/fake_clock.dart';
import '../../support/test_database.dart';

/// INV-18 — `current_stock` equals the sum of movements.
///
/// `04-invariants.md` calls this **the most important invariant and the least
/// verifiable**: it is an aggregation, so no `CHECK` reaches it. It is upheld by the
/// transaction that writes both (BR-60) and by `recalculateStock()` as the safety
/// net.
///
/// The document is also specific that this test **must run with volume, not with
/// three movements**, because volume is where sign errors show up. A hundred random
/// mutations is what it asks for and what runs below.
void main() {
  late AppDatabase database;
  late InventoryLocalDataSource dataSource;
  late FakeClock clock;

  setUp(() async {
    database = openTestDatabase();
    clock = FakeClock();
    dataSource = InventoryLocalDataSource(
      database,
      clock,
      OutboxWriter(database, clock),
    );
    await database
        .into(database.categoriesTable)
        .insert(_category.toInsertable());
    await database.batch((batch) {
      batch.insertAll(database.productsTable, [
        _product('prod-1').toInsertable(),
        _product('prod-2').toInsertable(),
        _product('prod-3').toInsertable(),
      ]);
    });
  });

  tearDown(() => database.close());

  group('recordMovement', () {
    test(
      'should write the movement and update the cache in one transaction',
      () async {
        // Arrange & Act
        await dataSource.recordMovement(
          productId: 'prod-1',
          type: 'opening_stock',
          baseQuantity: 48,
          occurredAt: 1,
        );

        // Assert
        final movements = await database
            .select(database.stockMovementsTable)
            .get();
        final product = await _product1(database);
        expect(movements, hasLength(1));
        expect(product.currentStock, 48);
      },
    );

    test('should leave neither the movement nor the cache behind when the '
        'insert is rejected', () async {
      // Arrange & Act
      // A shrinkage with no reason violates INV-19, so the insert fails inside
      // the transaction.
      Future<void> reasonlessShrinkage() => dataSource.recordMovement(
        productId: 'prod-1',
        type: 'shrinkage',
        baseQuantity: -2,
        occurredAt: 1,
      );

      // Assert
      // The pair is what matters. A cache updated without its movement would be a
      // number nobody can explain, and `recalculateStock` would silently revert it.
      await expectLater(reasonlessShrinkage, throwsA(anything));
      expect(
        await database.select(database.stockMovementsTable).get(),
        isEmpty,
      );
      expect((await _product1(database)).currentStock, 0);
    });

    test('BR-23: should let stock go negative rather than clamp it', () async {
      // Arrange & Act
      await dataSource.recordMovement(
        productId: 'prod-1',
        type: 'sale',
        baseQuantity: -5,
        referenceType: 'sale',
        referenceId: 'sale-1',
        occurredAt: 1,
      );

      // Assert
      // Negative stock means goods left without being recorded. It is information
      // the shopkeeper needs, shown highlighted — clamping it at the persistence
      // layer would erase the only signal there is.
      expect((await _product1(database)).currentStock, -5);
    });
    test(
      'D13: should stamp the movement and the cache with the injected clock',
      () async {
        // Arrange
        clock.current = DateTime(2026, 12, 10, 23, 30);
        final expected = clock.current.millisecondsSinceEpoch;

        // Act
        await dataSource.recordMovement(
          productId: 'prod-1',
          type: 'opening_stock',
          baseQuantity: 48,
          occurredAt: 1,
        );

        // Assert
        final movement = await database
            .select(database.stockMovementsTable)
            .getSingle();
        expect(movement.createdAt, expected);
        expect(movement.updatedAt, expected);
        expect((await _product1(database)).updatedAt, expected);
      },
    );

    test('D14, ADR-0029 rule 3: should leave one outbox row per movement, '
        'with the whole movement as its payload', () async {
      // Act
      await dataSource.recordMovement(
        productId: 'prod-1',
        type: 'sale',
        baseQuantity: -12,
        packagingQuantity: 1,
        referenceType: 'sale',
        referenceId: 'sale-1',
        occurredAt: 7,
      );

      // Assert
      final movement = await database
          .select(database.stockMovementsTable)
          .getSingle();
      final outbox = await database
          .select(database.syncOutboxTable)
          .getSingle();
      expect(outbox.entity, 'stock_movements');
      expect(outbox.entityId, movement.id);
      expect(outbox.operation, 'insert');
      final payload = jsonDecode(outbox.payload) as Map<String, Object?>;
      expect(payload['productId'], 'prod-1');
      expect(payload['type'], 'sale');
      expect(payload['baseQuantity'], -12);
      expect(payload['referenceId'], 'sale-1');
      expect(payload['occurredAt'], 7);
    });

    test(
      'D14: should leave no outbox row when the movement is rejected',
      () async {
        // Act
        final attempt = dataSource.recordMovement(
          productId: 'prod-1',
          type: 'shrinkage',
          baseQuantity: -1,
          occurredAt: 1,
        );

        // Assert
        // INV-19: a shrinkage without a reason is refused by the CHECK, and the
        // outbox row must go with it.
        await expectLater(attempt, throwsA(anything));
        expect(await database.select(database.syncOutboxTable).get(), isEmpty);
        expect((await _product1(database)).currentStock, 0);
      },
    );
  });

  group('recalculateStock', () {
    test(
      'INV-18: after 100 random movements, current_stock equals the sum',
      () async {
        // Arrange
        // Seeded so a failure is reproducible from the test output alone.
        final random = Random(20260815);
        const productIds = ['prod-1', 'prod-2', 'prod-3'];
        final expected = {for (final id in productIds) id: 0};

        // Act
        for (var i = 0; i < 100; i++) {
          final productId = productIds[random.nextInt(productIds.length)];
          // Mixed signs on purpose: volume is where a sign error shows, and a
          // hundred movements that all go one way would not find one.
          final quantity = random.nextInt(48) - 24;
          final isInbound = quantity >= 0;
          await dataSource.recordMovement(
            productId: productId,
            type: isInbound ? 'purchase' : 'sale',
            baseQuantity: quantity,
            baseUnitCost: isInbound ? 300 : null,
            referenceType: isInbound ? 'purchase' : 'sale',
            referenceId: 'ref-$i',
            occurredAt: 1_755_000_000_000 + i,
          );
          expected[productId] = expected[productId]! + quantity;
        }

        // Assert
        final products = await database.select(database.productsTable).get();
        for (final product in products) {
          expect(
            product.currentStock,
            expected[product.id],
            reason: 'cache diverged for ${product.id}',
          );
        }

        // And the cache agrees with a fresh aggregation over the movements, which is
        // the invariant stated literally.
        final corrections = await dataSource.recalculateStock();
        expect(
          corrections,
          0,
          reason: 'recalculation had to correct something',
        );
      },
    );

    test(
      'INV-18: recalculateStock repairs a manually corrupted cache',
      () async {
        // Arrange
        await dataSource.recordMovement(
          productId: 'prod-1',
          type: 'opening_stock',
          baseQuantity: 48,
          occurredAt: 1,
        );
        // Corrupt it the way reality would: a write that bypassed the transaction.
        await database.customStatement(
          "UPDATE products SET current_stock = 999 WHERE id = 'prod-1'",
        );

        // Act
        final corrections = await dataSource.recalculateStock();

        // Assert
        expect(corrections, 1);
        expect((await _product1(database)).currentStock, 48);
      },
    );

    test('should ignore soft-deleted movements when rebuilding', () async {
      // Arrange
      await dataSource.recordMovement(
        productId: 'prod-1',
        type: 'opening_stock',
        baseQuantity: 48,
        occurredAt: 1,
      );
      await dataSource.recordMovement(
        productId: 'prod-1',
        type: 'sale',
        baseQuantity: -8,
        occurredAt: 2,
      );
      await (database.update(database.stockMovementsTable)
            ..where((t) => t.baseQuantity.equals(-8)))
          .write(const StockMovementsTableCompanion(deletedAt: Value(99)));

      // Act
      final corrections = await dataSource.recalculateStock();

      // Assert
      // `01-data-model.md` derives current_stock from the product's **non-deleted**
      // movements. A rebuild that counted deleted rows would quietly disagree with
      // the definition it exists to enforce.
      expect(corrections, 1);
      expect((await _product1(database)).currentStock, 48);
    });

    test('should touch nothing when the cache already agrees', () async {
      // Arrange
      await dataSource.recordMovement(
        productId: 'prod-1',
        type: 'opening_stock',
        baseQuantity: 48,
        occurredAt: 1,
      );
      final before = await _product1(database);

      // Act
      final corrections = await dataSource.recalculateStock();

      // Assert
      // Rewriting every row would churn `updated_at` on the whole catalog, and in
      // Phase 6 that is an outbox entry per product per run — a sync storm produced
      // by a maintenance command.
      expect(corrections, 0);
      expect((await _product1(database)).updatedAt, before.updatedAt);
    });
  });
}

Future<Product> _product1(AppDatabase database) => (database.select(
  database.productsTable,
)..where((t) => t.id.equals('prod-1'))).getSingle();

const Category _category = Category(
  id: 'cat-1',
  name: 'Cerveza',
  sortOrder: 0,
  createdAt: 1,
  updatedAt: 1,
  deletedAt: null,
);

Product _product(String id) => Product(
  id: id,
  name: 'Producto $id',
  categoryId: 'cat-1',
  currentStock: 0,
  reorderLevel: 0,
  averageCost: 0,
  isReturnable: false,
  isChillable: false,
  isActive: true,
  pendingReview: false,
  createdByUserId: null,
  createdAt: 1,
  updatedAt: 1,
  deletedAt: null,
);
