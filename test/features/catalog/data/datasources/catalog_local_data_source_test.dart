import 'package:drift/drift.dart' show BooleanExpressionOperators, Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/database/seeds/demo_seed.dart';
import 'package:licoreria_system/core/datasources/inventory_local_data_source.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/clock.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/data/datasources/catalog_local_data_source.dart';
import 'package:licoreria_system/features/catalog/domain/entities/category.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_type.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product_with_packagings.dart';

import '../../../../support/catalog_fixtures.dart';
import '../../../../support/fake_clock.dart';
import '../../../../support/test_database.dart';

/// The datasource over [db], reading the time from [clock].
CatalogLocalDataSource _dataSourceOn(AppDatabase db, Clock clock) {
  final outbox = OutboxWriter(db, clock);
  return CatalogLocalDataSource(
    db,
    clock,
    outbox,
    InventoryLocalDataSource(db, clock, outbox),
  );
}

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
    dataSource = _dataSourceOn(db, const Clock());
    await db
        .into(db.categoriesTable)
        .insert(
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

  test('PR #9 review S1: should stamp the row and its outbox entry with the '
      'injected clock', () async {
    // Arrange
    final timed = _dataSourceOn(db, FakeClock());

    // Act
    await timed.renameCategory('cat-1', 'Cervezas');

    // Assert
    final category = await db.select(db.categoriesTable).getSingle();
    expect(category.updatedAt, tenAm.millisecondsSinceEpoch);
    final entry = await db.select(db.syncOutboxTable).getSingle();
    expect(entry.entityId, 'cat-1');
    expect(entry.createdAt, tenAm.millisecondsSinceEpoch);
  });

  group('watchCatalog', () {
    test('should emit a product with its packagings', () async {
      // Arrange
      await db.into(db.productsTable).insert(buildProduct().toInsertable());
      await db
          .into(db.packagingsTable)
          .insert(buildPackaging(id: 'p1', factor: 1).toInsertable());
      await db
          .into(db.packagingsTable)
          .insert(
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
      await db
          .into(db.packagingsTable)
          .insert(
            buildPackaging(
              id: 'p2',
              factor: 12,
              barcode: null,
              isDefault: false,
            ).toInsertable(),
          );
      await db
          .into(db.packagingsTable)
          .insert(buildPackaging(id: 'p1', factor: 1).toInsertable());

      // Act
      final entries = await dataSource.watchCatalog().first;

      // Assert
      // `Unidad` before `Jaba x12` is how she reads a price list, and ordering in
      // SQL rather than in Dart keeps one source of truth for it.
      expect(entries.single.packagings.map((p) => p.factor), [1, 12]);
    });

    test('should put a name with an accent, Ñ or small letters in its place, '
        'not after Z', () async {
      // Arrange
      for (final (id, name) in [
        ('prod-z', 'Zumo'),
        ('prod-n', 'Ñusta'),
        ('prod-a', 'Ánfora'),
        ('prod-p', 'pisco'),
      ]) {
        await db
            .into(db.productsTable)
            .insert(buildProduct(id: id, name: name).toInsertable());
        await db
            .into(db.packagingsTable)
            .insert(
              buildPackaging(
                id: 'pack-$id',
                productId: id,
                barcode: null,
              ).toInsertable(),
            );
      }

      // Act
      final entries = await dataSource.watchCatalog().first;

      // Assert
      expect(entries.map((e) => e.product.name), [
        'Ánfora',
        'Ñusta',
        'pisco',
        'Zumo',
      ]);
    });

    test('should exclude soft-deleted products and packagings', () async {
      // Arrange
      await db.into(db.productsTable).insert(buildProduct().toInsertable());
      await db
          .into(db.productsTable)
          .insert(
            buildProduct(
              id: 'prod-gone',
              name: 'Borrado',
              deletedAt: 99,
            ).toInsertable(),
          );
      await db
          .into(db.packagingsTable)
          .insert(buildPackaging(id: 'p1', factor: 1).toInsertable());
      await db
          .into(db.packagingsTable)
          .insert(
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
      await db
          .into(db.productsTable)
          .insert(buildProduct(isActive: false).toInsertable());
      await db
          .into(db.packagingsTable)
          .insert(buildPackaging(id: 'p1', factor: 1).toInsertable());

      // Act
      final entries = await dataSource.watchCatalog().first;

      // Assert
      // Inactive hides a product from the POS grid, not from the catalog. She has
      // to be able to see and reactivate it.
      expect(entries, hasLength(1));
      expect(entries.single.product.isActive, isFalse);
    });

    test('should keep a product with no packagings rather than hide it', () async {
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
      await db
          .into(db.packagingsTable)
          .insert(buildPackaging(id: 'p1', factor: 1).toInsertable());
      final emissions = dataSource.watchCatalog().take(2).toList();

      // Act
      await db
          .update(db.packagingsTable)
          .replace(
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
      await db
          .into(db.packagingsTable)
          .insert(
            buildPackaging(
              id: 'p1',
              factor: 1,
              barcode: '7750182001019',
            ).toInsertable(),
          );
      await db
          .into(db.packagingsTable)
          .insert(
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

    test(
      'BR-04: should return the product owning the matching packaging',
      () async {
        // Arrange & Act
        final entry = await dataSource.findByBarcode('7750182001019');

        // Assert
        expect(entry, isNotNull);
        expect(entry!.product.id, 'prod-1');
        // The whole aggregate comes back, not just the matched packaging: the screen
        // shows the product, and Phase 2's cart will need the siblings anyway.
        expect(entry.packagings, hasLength(2));
      },
    );

    test('should return null when nothing matches', () async {
      // Arrange & Act
      final entry = await dataSource.findByBarcode('0000000000000');

      // Assert
      // Not found is a normal outcome, not a failure. BR-93 turns it into an offer
      // to create the product — in Phase 1.
      expect(entry, isNull);
    });

    test(
      'should ignore a soft-deleted packaging holding the same barcode',
      () async {
        // Arrange
        await db
            .into(db.packagingsTable)
            .insert(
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
      },
    );

    test('should match a barcode on a non-default packaging', () async {
      // Arrange
      await db
          .into(db.packagingsTable)
          .insert(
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

  group('findReturnableLinks', () {
    Future<String> seededPilsenId() async {
      await db.close();
      db = openTestDatabase();
      dataSource = _dataSourceOn(db, const Clock());
      await DemoSeed.apply(db);
      final pilsen = await dataSource.findByBarcode('7750182001019');
      return pilsen!.product.id;
    }

    test('BR-31: should return each packaging\'s stored links, keyed by '
        'packaging', () async {
      // Arrange — the seeded Pilsen: unit → 1 bottle; crate → 12 bottles and
      // 1 crate (docs/domain/03-test-data.md).
      final pilsenId = await seededPilsenId();
      final packagings = (await dataSource.findByBarcode('7750182001019'))!
          .packagings;
      final unit = packagings.firstWhere((p) => p.factor == 1);
      final crate = packagings.firstWhere((p) => p.factor == 12);

      // Act
      final links = await dataSource.findReturnableLinks(pilsenId);

      // Assert
      expect(links.keys, unorderedEquals([unit.id, crate.id]));
      expect(links[unit.id]!.map((l) => l.quantity), [1]);
      expect(links[crate.id]!.map((l) => l.quantity), unorderedEquals([12, 1]));
    });

    test('should leave out a product with no links at all', () async {
      // Arrange
      await db.into(db.productsTable).insert(buildProduct().toInsertable());
      await db
          .into(db.packagingsTable)
          .insert(buildPackaging(id: 'p1').toInsertable());

      // Act
      final links = await dataSource.findReturnableLinks('prod-1');

      // Assert
      expect(links, isEmpty);
    });

    test('should ignore a soft-deleted link', () async {
      // Arrange
      await db.into(db.productsTable).insert(buildProduct().toInsertable());
      await db
          .into(db.productsTable)
          .insert(
            buildProduct(
              id: 'prod-returnable',
              isReturnable: true,
              isChillable: false,
            ).toInsertable(),
          );
      await db
          .into(db.packagingsTable)
          .insert(buildPackaging(id: 'pack-1').toInsertable());
      await db
          .into(db.packagingReturnablesTable)
          .insert(buildReturnableLink(id: 'gone', deletedAt: 5).toInsertable());

      // Act
      final links = await dataSource.findReturnableLinks('prod-1');

      // Assert
      expect(links, isEmpty);
    });

    test('should translate a database failure into an AppError', () async {
      // Arrange
      await db.close();

      // Act & Assert
      await expectLater(
        () => dataSource.findReturnableLinks('prod-1'),
        throwsA(isA<AppError>()),
      );

      // Reopened so tearDown has something to close.
      db = openTestDatabase();
    });
  });

  group('un-flagging a returnable — INV-08, D6.1 decided 2026-12-09', () {
    // The seed: the bottle is linked by the unit and the crate of both
    // Pilsen and Cusqueña; the plastic crate by both crates only
    // (docs/domain/03-test-data.md).
    Future<ProductWithPackagings> seededEnvase(String name) async {
      await db.close();
      db = openTestDatabase();
      dataSource = _dataSourceOn(db, const Clock());
      await DemoSeed.apply(db);
      final catalog = await dataSource.watchCatalog().first;
      return catalog.firstWhere((entry) => entry.product.name == name);
    }

    Future<int> liveLinksTo(String productId) async {
      final rows =
          await (db.select(db.packagingReturnablesTable)..where(
                (row) =>
                    row.returnableProductId.equals(productId) &
                    row.deletedAt.isNull(),
              ))
              .get();
      return rows.length;
    }

    test('findPackagingsLinkingTo should list only the linking packagings, '
        'under their products', () async {
      // Arrange
      final jaba = await seededEnvase('Jaba plástica x12');

      // Act
      final linking = await dataSource.findPackagingsLinkingTo(jaba.product.id);

      // Assert — ordered by product name; each holds only its crate.
      expect(linking.map((entry) => entry.product.name), [
        'Cerveza Cusqueña 620ml retornable',
        'Cerveza Pilsen 650ml retornable',
      ]);
      for (final entry in linking) {
        expect(entry.packagings.map((p) => p.factor), [12]);
      }
    });

    test('findPackagingsLinkingTo should put a name with an accent in its '
        'place', () async {
      // Arrange
      final jaba = await seededEnvase('Jaba plástica x12');
      await (db.update(db.productsTable)
            ..where((p) => p.name.equals('Cerveza Pilsen 650ml retornable')))
          .write(const ProductsTableCompanion(name: Value('Ámbar')));

      // Act
      final linking = await dataSource.findPackagingsLinkingTo(jaba.product.id);

      // Assert
      expect(linking.map((entry) => entry.product.name), [
        'Ámbar',
        'Cerveza Cusqueña 620ml retornable',
      ]);
    });

    // Each soft-delete filter in the query, pinned on its own: dropping any
    // one of the three must fail exactly one of these (PR #2 review).
    Future<List<String>> linkingNamesAfter(
      Future<void> Function(ProductWithPackagings pilsen) softDelete,
    ) async {
      final jaba = await seededEnvase('Jaba plástica x12');
      final before = await dataSource.findPackagingsLinkingTo(jaba.product.id);
      final pilsen = before.firstWhere(
        (entry) => entry.product.name == 'Cerveza Pilsen 650ml retornable',
      );
      await softDelete(pilsen);
      final after = await dataSource.findPackagingsLinkingTo(jaba.product.id);
      return after.map((entry) => entry.product.name).toList();
    }

    test('findPackagingsLinkingTo should skip a soft-deleted link', () async {
      final names = await linkingNamesAfter((pilsen) async {
        await (db.update(db.packagingReturnablesTable)..where(
              (row) => row.packagingId.equals(pilsen.packagings.single.id),
            ))
            .write(
              const PackagingReturnablesTableCompanion(deletedAt: Value(1)),
            );
      });

      expect(names, ['Cerveza Cusqueña 620ml retornable']);
    });

    test(
      'findPackagingsLinkingTo should skip a soft-deleted packaging',
      () async {
        final names = await linkingNamesAfter((pilsen) async {
          await (db.update(db.packagingsTable)
                ..where((row) => row.id.equals(pilsen.packagings.single.id)))
              .write(const PackagingsTableCompanion(deletedAt: Value(1)));
        });

        expect(names, ['Cerveza Cusqueña 620ml retornable']);
      },
    );

    test(
      'findPackagingsLinkingTo should skip a soft-deleted product',
      () async {
        final names = await linkingNamesAfter((pilsen) async {
          await (db.update(db.productsTable)
                ..where((row) => row.id.equals(pilsen.product.id)))
              .write(const ProductsTableCompanion(deletedAt: Value(1)));
        });

        expect(names, ['Cerveza Cusqueña 620ml retornable']);
      },
    );

    test('findPackagingsLinkingTo should group several packagings of one '
        'product, by factor', () async {
      // Arrange
      final bottle = await seededEnvase('Botella 650ml retornable');

      // Act
      final linking = await dataSource.findPackagingsLinkingTo(
        bottle.product.id,
      );

      // Assert
      expect(linking, hasLength(2));
      for (final entry in linking) {
        expect(entry.packagings.map((p) => p.factor), [1, 12]);
      }
    });

    test('findPackagingsLinkingTo should return nothing for a product no one '
        'links', () async {
      // Arrange
      await db.into(db.productsTable).insert(buildProduct().toInsertable());

      // Act & Assert
      expect(await dataSource.findPackagingsLinkingTo('prod-1'), isEmpty);
    });

    test('saveProduct should remove every link to it, with an outbox row '
        'each, when it is saved as not returnable', () async {
      // Arrange
      final bottle = await seededEnvase('Botella 650ml retornable');
      expect(await liveLinksTo(bottle.product.id), 4);
      await db.delete(db.syncOutboxTable).go();

      // Act
      await dataSource.saveProduct(
        product: bottle.product.copyWith(isReturnable: false),
        isNew: false,
        packagings: bottle.packagings,
        returnableLinksByPackagingId: const {},
      );

      // Assert
      expect(await liveLinksTo(bottle.product.id), 0);
      final outbox = await db.select(db.syncOutboxTable).get();
      final deletes = outbox.where(
        (row) =>
            row.entity == 'packaging_returnables' && row.operation == 'delete',
      );
      expect(deletes, hasLength(4));
      // Each row names the link it removes, in the payload and the entity id.
      for (final row in deletes) {
        expect(row.payload, '{"id":"${row.entityId}"}');
      }
      final linkIds = (await db.select(db.packagingReturnablesTable).get())
          .map((link) => link.id)
          .toSet();
      expect(
        deletes.map((row) => row.entityId).toSet().intersection(linkIds),
        isEmpty,
        reason: 'the removed links no longer exist',
      );
      // The other envase's links are untouched.
      final jaba = (await dataSource.watchCatalog().first).firstWhere(
        (entry) => entry.product.name == 'Jaba plástica x12',
      );
      expect(await liveLinksTo(jaba.product.id), 2);
    });

    test('saveProduct should not leave a self-link behind when the product '
        'is un-flagged with its own link in the draft (PR #2 B1)', () async {
      // Arrange — the form sends a draft entry for every packaging of the
      // product, and the picker offers the product itself.
      final bottle = await seededEnvase('Botella 650ml retornable');
      final own = bottle.packagings.first;
      final selfLink = buildReturnableLink(
        id: 'self-link',
        packagingId: own.id,
        returnableProductId: bottle.product.id,
      );

      // Act — drafted in the same edit that un-flags it.
      await dataSource.saveProduct(
        product: bottle.product.copyWith(isReturnable: false),
        isNew: false,
        packagings: bottle.packagings,
        returnableLinksByPackagingId: {
          own.id: [selfLink],
        },
      );

      // Assert
      expect(await liveLinksTo(bottle.product.id), 0);
    });

    test('saveProduct should remove a stored self-link that the draft sends '
        'back when the product is un-flagged (PR #2 B1)', () async {
      // Arrange — a self-link already stored while the product is returnable.
      final bottle = await seededEnvase('Botella 650ml retornable');
      final own = bottle.packagings.first;
      final selfLink = buildReturnableLink(
        id: 'self-link',
        packagingId: own.id,
        returnableProductId: bottle.product.id,
      );
      await dataSource.saveProduct(
        product: bottle.product,
        isNew: false,
        packagings: bottle.packagings,
        returnableLinksByPackagingId: {
          own.id: [selfLink],
        },
      );
      expect(await liveLinksTo(bottle.product.id), 5);

      // Act — the confirmed un-flag, with the draft still holding the link.
      await dataSource.saveProduct(
        product: bottle.product.copyWith(isReturnable: false),
        isNew: false,
        packagings: bottle.packagings,
        returnableLinksByPackagingId: {
          own.id: [selfLink],
        },
      );

      // Assert
      expect(await liveLinksTo(bottle.product.id), 0);
    });

    test('saveProduct should roll the un-flag and the cascade back together '
        'when an outbox write fails', () async {
      // Arrange — the product update and the link deletes succeed, then the
      // first `delete` outbox row is refused.
      final bottle = await seededEnvase('Botella 650ml retornable');
      await db.customStatement(
        'CREATE TRIGGER refuse_delete_rows BEFORE INSERT ON sync_outbox '
        "WHEN NEW.operation = 'delete' "
        "BEGIN SELECT RAISE(ABORT, 'refused'); END",
      );
      final outboxBefore = (await db.select(db.syncOutboxTable).get()).length;

      // Act
      Future<void> unflag() => dataSource.saveProduct(
        product: bottle.product.copyWith(isReturnable: false),
        isNew: false,
        packagings: bottle.packagings,
        returnableLinksByPackagingId: const {},
      );

      // Assert
      await expectLater(unflag, throwsA(isA<AppError>()));
      expect(await liveLinksTo(bottle.product.id), 4);
      final stored = await (db.select(
        db.productsTable,
      )..where((row) => row.id.equals(bottle.product.id))).getSingle();
      expect(stored.isReturnable, isTrue);
      expect((await db.select(db.syncOutboxTable).get()).length, outboxBefore);
    });

    test(
      'saveProduct should keep every link while it stays returnable',
      () async {
        // Arrange
        final bottle = await seededEnvase('Botella 650ml retornable');

        // Act
        await dataSource.saveProduct(
          product: bottle.product.copyWith(name: 'Botella 650ml'),
          isNew: false,
          packagings: bottle.packagings,
          returnableLinksByPackagingId: const {},
        );

        // Assert
        expect(await liveLinksTo(bottle.product.id), 4);
      },
    );

    test('findPackagingsLinkingTo should translate a database failure into '
        'an AppError', () async {
      // Arrange
      await db.close();

      // Act & Assert
      await expectLater(
        () => dataSource.findPackagingsLinkingTo('prod-1'),
        throwsA(isA<AppError>()),
      );

      // Reopened so tearDown has something to close.
      db = openTestDatabase();
    });
  });

  group('against the demo seed', () {
    test(
      'should return the twelve seeded products with their packagings',
      () async {
        // Arrange
        await db.close();
        db = openTestDatabase();
        dataSource = _dataSourceOn(db, const Clock());
        await DemoSeed.apply(db);

        // Act
        final entries = await dataSource.watchCatalog().first;

        // Assert
        // The realistic case, and the one that catches an ordering or grouping bug
        // that three hand-built rows would not.
        expect(entries, hasLength(12));
        expect(entries.every((entry) => entry.packagings.isNotEmpty), isTrue);
        expect(
          entries.map((entry) => entry.product.name).toList(),
          orderedEquals(
            entries.map((entry) => entry.product.name).toList()..sort(),
          ),
        );
      },
    );

    test('should find the seeded Pilsen by its unit barcode', () async {
      // Arrange
      await db.close();
      db = openTestDatabase();
      dataSource = _dataSourceOn(db, const Clock());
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

  group('saveProduct', () {
    test('should create a product, its packaging and their outbox rows in '
        'one call', () async {
      // Arrange
      final product = buildProduct(id: 'prod-new');
      final packaging = buildPackaging(id: 'pack-new', productId: 'prod-new');

      // Act
      final entry = await dataSource.saveProduct(
        product: product,
        isNew: true,
        packagings: [packaging],
        returnableLinksByPackagingId: const {},
      );

      // Assert
      expect(entry.product.id, 'prod-new');
      expect(entry.packagings, hasLength(1));
      final stored = await db.select(db.productsTable).getSingle();
      expect(stored.id, 'prod-new');

      // ADR-0029 rule 1: the outbox row is written in the same transaction.
      final outbox = await db.select(db.syncOutboxTable).get();
      expect(
        outbox.map((row) => row.entity),
        containsAll(['products', 'packagings']),
      );
      expect(
        outbox.firstWhere((row) => row.entity == 'products').entityId,
        'prod-new',
      );
    });

    test('should update an existing product and packaging in place, never '
        'inserting a duplicate row', () async {
      // Arrange
      final product = buildProduct(id: 'prod-1');
      final packaging = buildPackaging(id: 'pack-1', productId: 'prod-1');
      await dataSource.saveProduct(
        product: product,
        isNew: true,
        packagings: [packaging],
        returnableLinksByPackagingId: const {},
      );

      // Act
      final renamed = product.copyWith(name: 'Nombre corregido');
      await dataSource.saveProduct(
        product: renamed,
        isNew: false,
        packagings: [packaging],
        returnableLinksByPackagingId: const {},
      );

      // Assert
      final products = await db.select(db.productsTable).get();
      expect(products, hasLength(1));
      expect(products.single.name, 'Nombre corregido');
    });

    test('should keep what changed since the form opened — stock, cost, '
        'activation — and bump updated_at', () async {
      // Arrange — the form's snapshot is taken here...
      final snapshot = buildProduct(
        id: 'prod-1',
        currentStock: 48,
        averageCost: 310,
        updatedAt: 1,
      );
      final packaging = buildPackaging(id: 'pack-1', productId: 'prod-1');
      await dataSource.saveProduct(
        product: snapshot,
        isNew: true,
        packagings: [packaging],
        returnableLinksByPackagingId: const {},
      );
      // ...then, while she edits, a sale moves stock, a purchase moves cost
      // and the listing deactivates the product.
      await (db.update(
        db.productsTable,
      )..where((row) => row.id.equals('prod-1'))).write(
        const ProductsTableCompanion(
          currentStock: Value(40),
          averageCost: Value(325),
          isActive: Value(false),
        ),
      );

      // Act — the form saves what it opened with, plus her rename.
      final entry = await dataSource.saveProduct(
        product: snapshot.copyWith(name: 'Nombre corregido'),
        isNew: false,
        packagings: [packaging],
        returnableLinksByPackagingId: const {},
      );

      // Assert — PR #1 review: replacing the whole row reverted all three.
      final stored = await db.select(db.productsTable).getSingle();
      expect(stored.name, 'Nombre corregido');
      expect(stored.currentStock, 40);
      expect(stored.averageCost, 325);
      expect(stored.isActive, isFalse);
      expect(stored.updatedAt, greaterThan(1));
      // What the caller gets back, and what the outbox describes, is the
      // stored row — not the stale snapshot.
      expect(entry.product, stored);
    });

    test('INV-08: rejects a returnable link whose product is not a '
        'returnable', () async {
      // Arrange
      await db
          .into(db.productsTable)
          .insert(buildProduct(id: 'prod-not-returnable').toInsertable());
      final product = buildProduct(id: 'prod-2');
      final packaging = buildPackaging(id: 'pack-2', productId: 'prod-2');

      // Act
      Future<void> saveWithBadLink() => dataSource.saveProduct(
        product: product,
        isNew: true,
        packagings: [packaging],
        returnableLinksByPackagingId: {
          'pack-2': [
            buildReturnableLink(
              packagingId: 'pack-2',
              returnableProductId: 'prod-not-returnable',
            ),
          ],
        },
      );

      // Assert
      await expectLater(
        saveWithBadLink,
        throwsA(isA<AppError>().having((e) => e.code, 'code', 'INV-08')),
      );
      // Nothing partial survives: the new product's insert rolled back with
      // the rejected link. The pre-existing product used as the (invalid)
      // link target is untouched.
      expect(
        await (db.select(
          db.productsTable,
        )..where((row) => row.id.equals('prod-2'))).get(),
        isEmpty,
      );
    });

    test(
      'INV-04: two products with no barcode can coexist when it is NULL',
      () async {
        // Arrange — why QuickAddProductUseCase stores NULL, never '' (PR #1
        // review): the unique index exempts NULL and nothing else.
        Future<void> saveBarcodeless(String id, String? barcode) =>
            dataSource.saveProduct(
              product: buildProduct(id: id),
              isNew: true,
              packagings: [
                buildPackaging(id: 'pack-$id', productId: id, barcode: barcode),
              ],
              returnableLinksByPackagingId: const {},
            );

        // Act & Assert
        await saveBarcodeless('a', null);
        await expectLater(saveBarcodeless('b', null), completes);
        await saveBarcodeless('c', '');
        await expectLater(saveBarcodeless('d', ''), throwsA(isA<AppError>()));
      },
    );

    test('should persist the returnable links a packaging implies', () async {
      // Arrange
      await db
          .into(db.productsTable)
          .insert(
            buildProduct(
              id: 'prod-crate',
              isReturnable: true,
              isChillable: false,
            ).toInsertable(),
          );
      final product = buildProduct(id: 'prod-3');
      final packaging = buildPackaging(id: 'pack-3', productId: 'prod-3');

      // Act
      await dataSource.saveProduct(
        product: product,
        isNew: true,
        packagings: [packaging],
        returnableLinksByPackagingId: {
          'pack-3': [
            buildReturnableLink(
              id: 'link-1',
              packagingId: 'pack-3',
              returnableProductId: 'prod-crate',
              quantity: 12,
            ),
          ],
        },
      );

      // Assert
      final links = await db.select(db.packagingReturnablesTable).get();
      expect(links, hasLength(1));
      expect(links.single.quantity, 12);
    });

    test('should remove a returnable link that is no longer in the desired '
        'set', () async {
      // Arrange
      await db
          .into(db.productsTable)
          .insert(
            buildProduct(
              id: 'prod-crate',
              isReturnable: true,
              isChillable: false,
            ).toInsertable(),
          );
      final product = buildProduct(id: 'prod-4');
      final packaging = buildPackaging(id: 'pack-4', productId: 'prod-4');
      await dataSource.saveProduct(
        product: product,
        isNew: true,
        packagings: [packaging],
        returnableLinksByPackagingId: {
          'pack-4': [
            buildReturnableLink(
              id: 'link-2',
              packagingId: 'pack-4',
              returnableProductId: 'prod-crate',
            ),
          ],
        },
      );

      // Act — save again with no links for this packaging.
      await dataSource.saveProduct(
        product: product,
        isNew: false,
        packagings: [packaging],
        returnableLinksByPackagingId: const {'pack-4': []},
      );

      // Assert
      expect(await db.select(db.packagingReturnablesTable).get(), isEmpty);
    });

    test('ADR-0029: rolls back the outbox row together with the entity it '
        'describes when the transaction fails', () async {
      // Arrange — the second packaging violates INV-03 (same active factor
      // twice), which only fails once the first packaging and its outbox row
      // are already written inside the same transaction.
      final product = buildProduct(id: 'prod-fail');
      final packagings = [
        buildPackaging(id: 'pack-fail-1', productId: 'prod-fail', factor: 1),
        buildPackaging(
          id: 'pack-fail-2',
          productId: 'prod-fail',
          factor: 1,
          isDefault: false,
          barcode: null,
        ),
      ];

      // Act
      Future<void> saveWithConflict() => dataSource.saveProduct(
        product: product,
        isNew: true,
        packagings: packagings,
        returnableLinksByPackagingId: const {},
      );

      // Assert
      await expectLater(saveWithConflict, throwsA(isA<AppError>()));

      // Neither the product, the first packaging, nor either outbox row
      // survived — a partial write here is exactly what ADR-0029 exists to
      // make impossible.
      expect(await db.select(db.productsTable).get(), isEmpty);
      expect(await db.select(db.packagingsTable).get(), isEmpty);
      expect(await db.select(db.syncOutboxTable).get(), isEmpty);
    });

    test('ADR-0029: rolls back a returnable link\'s outbox row together '
        'with the link when a later write in the same call fails', () async {
      // Arrange — two links share the same id: the first insert (and its
      // outbox row) succeeds, the second collides on the primary key and
      // has to take everything written before it in this call down with it.
      await db
          .into(db.productsTable)
          .insert(
            buildProduct(
              id: 'prod-crate',
              isReturnable: true,
              isChillable: false,
            ).toInsertable(),
          );
      final product = buildProduct(id: 'prod-fail-2');
      final packaging = buildPackaging(
        id: 'pack-fail-2',
        productId: 'prod-fail-2',
      );

      // Act
      Future<void> saveWithDuplicateLink() => dataSource.saveProduct(
        product: product,
        isNew: true,
        packagings: [packaging],
        returnableLinksByPackagingId: {
          'pack-fail-2': [
            buildReturnableLink(
              id: 'link-dup',
              packagingId: 'pack-fail-2',
              returnableProductId: 'prod-crate',
            ),
            buildReturnableLink(
              id: 'link-dup',
              packagingId: 'pack-fail-2',
              returnableProductId: 'prod-crate',
              quantity: 2,
            ),
          ],
        },
      );

      // Assert
      await expectLater(saveWithDuplicateLink, throwsA(isA<AppError>()));

      // Neither the new product, its packaging, the first (successfully
      // inserted) link, nor any outbox row survived.
      expect(
        await (db.select(
          db.productsTable,
        )..where((row) => row.id.equals('prod-fail-2'))).get(),
        isEmpty,
      );
      expect(await db.select(db.packagingsTable).get(), isEmpty);
      expect(await db.select(db.packagingReturnablesTable).get(), isEmpty);
      expect(await db.select(db.syncOutboxTable).get(), isEmpty);
    });
  });

  group('setProductActive', () {
    test('should toggle is_active and be reversible', () async {
      // Arrange
      await db
          .into(db.productsTable)
          .insert(buildProduct(id: 'prod-toggle').toInsertable());

      // Act
      await dataSource.setProductActive('prod-toggle', isActive: false);
      final deactivated = await (db.select(
        db.productsTable,
      )..where((row) => row.id.equals('prod-toggle'))).getSingle();

      await dataSource.setProductActive('prod-toggle', isActive: true);
      final reactivated = await (db.select(
        db.productsTable,
      )..where((row) => row.id.equals('prod-toggle'))).getSingle();

      // Assert
      expect(deactivated.isActive, isFalse);
      expect(reactivated.isActive, isTrue);
    });

    test('should write an outbox row for the toggle', () async {
      // Arrange
      await db
          .into(db.productsTable)
          .insert(buildProduct(id: 'prod-toggle').toInsertable());

      // Act
      await dataSource.setProductActive('prod-toggle', isActive: false);

      // Assert
      final outbox = await db.select(db.syncOutboxTable).get();
      expect(
        outbox.where(
          (row) => row.entity == 'products' && row.entityId == 'prod-toggle',
        ),
        isNotEmpty,
      );
    });
  });

  group('setPackagingActive', () {
    test('INV-02: refuses to deactivate the only active packaging', () async {
      // Arrange
      await db.into(db.productsTable).insert(buildProduct().toInsertable());
      await db
          .into(db.packagingsTable)
          .insert(buildPackaging(id: 'p1', factor: 1).toInsertable());

      // Act
      Future<void> deactivateOnly() =>
          dataSource.setPackagingActive('p1', isActive: false);

      // Assert
      await expectLater(
        deactivateOnly,
        throwsA(isA<AppError>().having((e) => e.code, 'code', 'INV-02')),
      );
      final packaging = await db.select(db.packagingsTable).getSingle();
      expect(packaging.isActive, isTrue);
    });

    test('INV-01: promotes another active packaging to default when the '
        'default is deactivated', () async {
      // Arrange
      await db.into(db.productsTable).insert(buildProduct().toInsertable());
      await db
          .into(db.packagingsTable)
          .insert(
            buildPackaging(id: 'p1', factor: 1, isDefault: true).toInsertable(),
          );
      await db
          .into(db.packagingsTable)
          .insert(
            buildPackaging(
              id: 'p2',
              factor: 12,
              barcode: null,
              isDefault: false,
            ).toInsertable(),
          );

      // Act
      await dataSource.setPackagingActive('p1', isActive: false);

      // Assert
      final packagings = await db.select(db.packagingsTable).get();
      final p1 = packagings.firstWhere((p) => p.id == 'p1');
      final p2 = packagings.firstWhere((p) => p.id == 'p2');
      expect(p1.isActive, isFalse);
      expect(p1.isDefault, isFalse);
      expect(p2.isDefault, isTrue);
    });

    test('reactivating a packaging does not restore its former default '
        'status', () async {
      // Arrange
      await db.into(db.productsTable).insert(buildProduct().toInsertable());
      await db
          .into(db.packagingsTable)
          .insert(
            buildPackaging(id: 'p1', factor: 1, isDefault: true).toInsertable(),
          );
      await db
          .into(db.packagingsTable)
          .insert(
            buildPackaging(
              id: 'p2',
              factor: 12,
              barcode: null,
              isDefault: false,
            ).toInsertable(),
          );
      await dataSource.setPackagingActive('p1', isActive: false);

      // Act
      await dataSource.setPackagingActive('p1', isActive: true);

      // Assert
      final packagings = await db.select(db.packagingsTable).get();
      final p1 = packagings.firstWhere((p) => p.id == 'p1');
      final p2 = packagings.firstWhere((p) => p.id == 'p2');
      expect(p1.isActive, isTrue);
      expect(p1.isDefault, isFalse);
      expect(p2.isDefault, isTrue);
    });
  });

  group('recordStocktake', () {
    const id = 'prod-1';
    late FakeClock clock;
    late CatalogLocalDataSource counting;
    late InventoryLocalDataSource inventory;

    /// A product as the app creates it: stock 0, with its factor-1 packaging.
    Future<void> addProduct({
      bool isReturnable = false,
      bool pendingReview = false,
      bool isActive = true,
      int? deletedAt,
    }) async {
      await db
          .into(db.productsTable)
          .insert(
            buildProduct(
              currentStock: 0,
              isReturnable: isReturnable,
              isChillable: false,
              pendingReview: pendingReview,
              isActive: isActive,
              deletedAt: deletedAt,
            ).toInsertable(),
          );
      await db
          .into(db.packagingsTable)
          .insert(buildPackaging(chilledSurcharge: null).toInsertable());
    }

    /// Stock only ever moves through a movement (INV-18).
    Future<void> move(String type, int quantity) => inventory.recordMovement(
      productId: id,
      type: type,
      baseQuantity: quantity,
      occurredAt: clock.now().millisecondsSinceEpoch,
    );

    Future<int> stock() async =>
        (await db.select(db.productsTable).getSingle()).currentStock;

    Future<List<StockMovementsTableData>> movements() =>
        db.select(db.stockMovementsTable).get();

    /// The movement [count] wrote.
    Future<StockMovementsTableData> countedBy(
      Future<int> Function() count,
    ) async {
      final before = (await movements()).map((m) => m.id).toSet();
      await count();
      return (await movements()).singleWhere((m) => !before.contains(m.id));
    }

    setUp(() {
      clock = FakeClock();
      counting = _dataSourceOn(db, clock);
      inventory = InventoryLocalDataSource(db, clock, OutboxWriter(db, clock));
    });

    test('BR-65: should record the first count as opening_stock, with no '
        'reason, packaging, cost or reference, and one outbox row', () async {
      // Arrange
      await addProduct();

      // Act
      final difference = await counting.recordStocktake(id, 12);

      // Assert
      expect(difference, 12);
      expect(await stock(), 12);
      final movement = (await movements()).single;
      expect(movement.type, 'opening_stock');
      expect(movement.baseQuantity, 12);
      expect(movement.reason, isNull);
      expect(movement.packagingId, isNull);
      expect(movement.packagingQuantity, isNull);
      expect(movement.baseUnitCost, isNull);
      expect(movement.referenceType, isNull);
      expect(movement.referenceId, isNull);
      expect(movement.occurredAt, tenAm.millisecondsSinceEpoch);
      final entry = await db.select(db.syncOutboxTable).getSingle();
      expect(entry.entityId, movement.id);
    });

    test('BR-65, INV-19: should record a later count as an adjustment with '
        'reason stocktake, up or down', () async {
      // Arrange
      await addProduct();
      await move('opening_stock', 8);

      // Act
      final up = await countedBy(() => counting.recordStocktake(id, 30));
      final down = await countedBy(() => counting.recordStocktake(id, 10));

      // Assert
      expect(
        (up.type, up.baseQuantity, up.reason),
        ('adjustment', 22, 'stocktake'),
      );
      expect(
        (down.type, down.baseQuantity, down.reason),
        ('adjustment', -20, 'stocktake'),
      );
      expect(down.packagingId, isNull);
      expect(down.packagingQuantity, isNull);
      expect(down.baseUnitCost, isNull);
      expect(down.referenceType, isNull);
      expect(down.referenceId, isNull);
      expect(await stock(), 10);
    });

    test('BR-65: should not count a deleted opening_stock, so the next count '
        'is the opening_stock again', () async {
      // Arrange
      await addProduct();
      await move('opening_stock', 8);
      await db
          .update(db.stockMovementsTable)
          .write(const StockMovementsTableCompanion(deletedAt: Value(2)));
      await inventory.recalculateStock();

      // Act
      final movement = await countedBy(() => counting.recordStocktake(id, 5));

      // Assert
      expect(
        (movement.type, movement.baseQuantity, movement.reason),
        ('opening_stock', 5, null),
      );
    });

    test('BR-65: should take the difference from the stock at the moment of '
        'saving, and leave the stock at what was counted', () async {
      // Arrange
      await addProduct();
      await move('opening_stock', 20);
      final shown = await stock();
      await move('sale', -3);

      // Act
      final difference = await counting.recordStocktake(id, 18);

      // Assert
      expect(shown, 20);
      expect(difference, 1);
      expect(await stock(), 18);
    });

    test('BR-65: should record nothing when there is no difference, and the '
        'next count with one is still the opening_stock', () async {
      // Arrange
      await addProduct();

      // Act
      final difference = await counting.recordStocktake(id, 0);

      // Assert
      expect(difference, 0);
      expect(await movements(), isEmpty);
      expect(await db.select(db.syncOutboxTable).get(), isEmpty);
      final next = await countedBy(() => counting.recordStocktake(id, 4));
      expect(next.type, 'opening_stock');
    });

    test(
      'BR-65, BR-32: should record a negative opening_stock for a returnable '
      'whose stock came from the empties received',
      () async {
        // Arrange
        await addProduct(isReturnable: true);
        await move('sale', 6);

        // Act
        final movement = await countedBy(() => counting.recordStocktake(id, 2));

        // Assert
        expect((movement.type, movement.baseQuantity), ('opening_stock', -4));
        expect(await stock(), 2);
      },
    );

    test('BR-23: should count a negative stock up', () async {
      // Arrange
      await addProduct();
      await move('sale', -5);

      // Act
      final difference = await counting.recordStocktake(id, 20);

      // Assert
      expect(difference, 25);
      expect(await stock(), 20);
    });

    test('BR-114: should keep the pending review mark', () async {
      // Arrange
      await addProduct(pendingReview: true);

      // Act
      await counting.recordStocktake(id, 7);

      // Assert
      final product = await db.select(db.productsTable).getSingle();
      expect(product.pendingReview, isTrue);
    });

    test('BR-65: should refuse to count an inactive product, and write '
        'nothing', () async {
      // Arrange
      await addProduct(isActive: false);

      // Act & Assert
      await expectLater(
        counting.recordStocktake(id, 12),
        throwsA(
          isA<BusinessError>()
              .having((e) => e.code, 'code', 'BR-65')
              .having(
                (e) => e.message,
                'message',
                CatalogStrings.stocktakeInactive,
              ),
        ),
      );
      expect(await stock(), 0);
      expect(await movements(), isEmpty);
    });

    group('should refuse with a message of its own, and write nothing,', () {
      final notFound = throwsA(
        isA<BusinessError>().having(
          (e) => e.message,
          'message',
          CatalogStrings.productNotFound,
        ),
      );

      test('a deleted product', () async {
        // Arrange
        await addProduct(deletedAt: 2);

        // Act & Assert
        await expectLater(counting.recordStocktake(id, 12), notFound);
        expect(await stock(), 0);
        expect(await movements(), isEmpty);
      });

      test('a product the catalog does not have', () async {
        // Act & Assert
        await expectLater(counting.recordStocktake('missing', 12), notFound);
        expect(await movements(), isEmpty);
      });
    });

    test('INV-18: after counts of every kind mixed with other movements, '
        'current_stock equals the sum of the movements', () async {
      // Arrange
      await addProduct();

      // Act
      await move('sale', -3);
      await counting.recordStocktake(id, 12);
      await move('sale', -5);
      await counting.recordStocktake(id, 30);
      await counting.recordStocktake(id, 30);
      await move('sale', -31);
      await counting.recordStocktake(id, 0);
      await move('sale', 4);
      await counting.recordStocktake(id, 1);

      // Assert
      final sum = (await movements()).fold(0, (a, m) => a + m.baseQuantity);
      expect(await stock(), 1);
      expect(sum, 1);
      expect(await inventory.recalculateStock(), 0);
    });
  });
}
