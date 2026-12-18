import 'dart:convert';

import 'package:drift/drift.dart' hide isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/database/product_outbox_payload.dart';
import 'package:licoreria_system/core/datasources/inventory_local_data_source.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';
import 'package:licoreria_system/features/purchases/data/datasources/purchases_local_data_source.dart';
import 'package:licoreria_system/features/purchases/data/datasources/purchases_outbox_serializer.dart';
import 'package:licoreria_system/features/purchases/domain/entities/handed_returnable.dart';
import 'package:licoreria_system/features/purchases/domain/entities/price_under_cost.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchasable_packaging.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchasable_product.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_document_type.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_line.dart';
import 'package:licoreria_system/features/purchases/domain/entities/recorded_purchase.dart';

import '../../../../support/fake_clock.dart';
import '../../../../support/purchases_fixtures.dart';
import '../../../../support/test_database.dart';

/// The purchase's one transaction — F5 step 4, ADR-0024 — against a real
/// in-memory database. Stock is built only through movements (INV-18).
void main() {
  late AppDatabase db;
  late FakeClock clock;
  late InventoryLocalDataSource inventory;
  late PurchasesLocalDataSource dataSource;

  setUp(() async {
    db = openTestDatabase();
    clock = FakeClock();
    final outbox = OutboxWriter(db, clock);
    inventory = InventoryLocalDataSource(db, clock, outbox);
    dataSource = PurchasesLocalDataSource(db, clock, outbox, inventory);
    await seedPurchasesCatalog(db);
  });

  tearDown(() => db.close());

  int now() => clock.now().millisecondsSinceEpoch;

  /// [packs] of the crate of 12 of Pilsen, at [costPerPack].
  PurchaseLine crate({
    int packs = 2,
    int costPerPack = 3000,
    int factor = 12,
  }) => PurchaseLine(
    productId: 'prod-pilsen',
    packagingId: 'pack-pilsen-crate',
    factor: factor,
    packs: packs,
    costPerPack: costPerPack,
  );

  /// [packs] bottles of Pilsen, at [costPerPack] each.
  PurchaseLine bottles({required int packs, required int costPerPack}) =>
      PurchaseLine(
        productId: 'prod-pilsen',
        packagingId: 'pack-pilsen-unit',
        factor: 1,
        packs: packs,
        costPerPack: costPerPack,
      );

  const rum = PurchaseLine(
    productId: 'prod-rum',
    packagingId: 'pack-rum',
    factor: 1,
    packs: 6,
    costPerPack: 2400,
  );

  /// The rows the screen shows for [lines] with nothing handed: the crate of
  /// Pilsen carries 12 bottles and a crate per pack (BR-31).
  List<HandedReturnable> noneHanded(List<PurchaseLine> lines) {
    final crates = lines
        .where((line) => line.packagingId == 'pack-pilsen-crate')
        .fold(0, (sum, line) => sum + line.packs);
    return [
      if (crates > 0) ...[
        HandedReturnable(
          returnableProductId: 'prod-bottle',
          carried: crates * 12,
          count: 0,
        ),
        HandedReturnable(
          returnableProductId: 'prod-crate',
          carried: crates,
          count: 0,
        ),
      ],
    ];
  }

  /// Records [lines] with [handed], or with every row the lines carry at 0.
  Future<RecordedPurchase> record(
    List<PurchaseLine> lines, {
    String userId = 'user-admin',
    String? authorizedByUserId,
    PurchaseDocumentType documentType = PurchaseDocumentType.none,
    String? documentNumber,
    String? supplierId,
    List<HandedReturnable>? handed,
  }) => dataSource.recordPurchase(
    lines: lines,
    documentType: documentType,
    documentNumber: documentNumber,
    userId: userId,
    authorizedByUserId: authorizedByUserId,
    supplierId: supplierId,
    handedReturnables: handed ?? noneHanded(lines),
  );

  Future<int> stockOf(String productId) async => (await (db.select(
    db.productsTable,
  )..where((p) => p.id.equals(productId))).getSingle()).currentStock;

  Future<({int stock, int cost})> pilsen() async {
    final row = await (db.select(
      db.productsTable,
    )..where((p) => p.id.equals('prod-pilsen'))).getSingle();
    return (stock: row.currentStock, cost: row.averageCost);
  }

  /// [units] of Pilsen leave, as a sale does — no cash session needed here,
  /// since the movement is what the cost reads.
  Future<void> sell(int units) => inventory.recordMovement(
    productId: 'prod-pilsen',
    type: 'sale',
    baseQuantity: -units,
    occurredAt: now(),
  );

  Future<int> count(String table) async =>
      (await db.customSelect('SELECT COUNT(*) AS n FROM $table').getSingle())
          .read<int>('n');

  /// Nothing of a purchase is in the database, and Pilsen is as it was.
  Future<void> expectNothingWritten({
    int outboxBefore = 0,
    ({int stock, int cost}) pilsenBefore = (stock: 0, cost: 0),
    int movementsBefore = 0,
  }) async {
    expect(await count('purchases'), 0);
    expect(await count('purchase_lines'), 0);
    expect(await count('stock_movements'), movementsBefore);
    expect(await count('sync_outbox'), outboxBefore);
    expect(await pilsen(), pilsenBefore);
  }

  group('watchPurchasableProducts', () {
    test('should list every product not deleted, inactive ones included, '
        'with its packagings not deleted', () async {
      // Arrange
      await db.customStatement(
        "UPDATE packagings SET deleted_at = 9 WHERE id = 'pack-pilsen-box'",
      );

      // Act
      final products = await dataSource.watchPurchasableProducts().first;

      // Assert
      expect(products.map((p) => p.id), [
        'prod-bottle',
        'prod-pilsen',
        'prod-crate',
        'prod-gone',
        'prod-rum',
      ]);
      final pilsen = products[1];
      expect(pilsen.name, 'Cerveza Pilsen 650ml retornable');
      expect(pilsen.isActive, isTrue);
      expect(pilsen.packagings, const [
        PurchasablePackaging(
          id: 'pack-pilsen-unit',
          name: 'Botella',
          factor: 1,
          barcode: '7750182000123',
          isPurchaseType: true,
          isActive: true,
          price: 450,
          returnables: {},
        ),
        PurchasablePackaging(
          id: 'pack-pilsen-six',
          name: 'Six-pack',
          factor: 6,
          barcode: null,
          isPurchaseType: false,
          isActive: true,
          price: 2600,
          returnables: {},
        ),
        PurchasablePackaging(
          id: 'pack-pilsen-crate',
          name: 'Jaba x12',
          factor: 12,
          barcode: null,
          isPurchaseType: true,
          isActive: true,
          price: 4500,
          returnables: {'prod-bottle': 12, 'prod-crate': 1},
        ),
      ]);
      expect(products[3].isActive, isFalse);
    });

    /// The returnables [packagingId] carries, in the order they came.
    Future<List<(String, int)>> returnablesOf(
      String packagingId, [
      List<PurchasableProduct>? products,
    ]) async {
      final read =
          products ?? await dataSource.watchPurchasableProducts().first;
      final packaging = read
          .expand((product) => product.packagings)
          .singleWhere((packaging) => packaging.id == packagingId);
      return [
        for (final MapEntry(:key, :value) in packaging.returnables.entries)
          (key, value),
      ];
    }

    test('BR-31: a packaging carries the returnables of its links, in the '
        'order they were linked; the others carry none', () async {
      // Act
      final products = await dataSource.watchPurchasableProducts().first;

      // Assert
      expect(await returnablesOf('pack-pilsen-crate', products), [
        ('prod-bottle', 12),
        ('prod-crate', 1),
      ]);
      final others = [
        for (final product in products)
          for (final packaging in product.packagings)
            if (packaging.id != 'pack-pilsen-crate') packaging.returnables,
      ];
      expect(others, everyElement(isEmpty));
    });

    test('BR-31: the link order is the order of creation, not of the '
        'returnable', () async {
      // Arrange
      await db.customStatement(
        "UPDATE packaging_returnables SET created_at = 9 WHERE id = 'link-1'",
      );

      // Act & Assert
      expect(await returnablesOf('pack-pilsen-crate'), [
        ('prod-crate', 1),
        ('prod-bottle', 12),
      ]);
    });

    test('BR-31: links created at the same instant follow the returnable\'s '
        'name, not their ids', () async {
      // Arrange: one save links both at once, and the crate's link gets the
      // lower id, as UUID v7s of one millisecond may come.
      await db.customStatement(
        "UPDATE packaging_returnables SET id = 'link-9' WHERE id = 'link-1'",
      );
      await db.customStatement(
        'UPDATE packaging_returnables SET created_at = 1',
      );

      // Act & Assert: "Botella 650ml retornable" before "Jaba plástica x12".
      expect(await returnablesOf('pack-pilsen-crate'), [
        ('prod-bottle', 12),
        ('prod-crate', 1),
      ]);
    });

    test('INV-08: a deleted link implies nothing', () async {
      // Arrange
      await db.customStatement(
        "UPDATE packaging_returnables SET deleted_at = 9 WHERE id = 'link-1'",
      );

      // Act & Assert
      expect(await returnablesOf('pack-pilsen-crate'), [('prod-crate', 1)]);
    });

    test('INV-08: a link to a deleted returnable implies nothing', () async {
      // Arrange
      await db.customStatement(
        "UPDATE products SET deleted_at = 9 WHERE id = 'prod-crate'",
      );

      // Act & Assert
      expect(await returnablesOf('pack-pilsen-crate'), [('prod-bottle', 12)]);
    });

    test('BR-32: a link to an inactive returnable is kept, and the returnable '
        'is listed with its name and stock', () async {
      // Arrange
      await db.customStatement(
        "UPDATE products SET is_active = 0 WHERE id = 'prod-bottle'",
      );

      // Act
      final products = await dataSource.watchPurchasableProducts().first;

      // Assert
      expect(await returnablesOf('pack-pilsen-crate', products), [
        ('prod-bottle', 12),
        ('prod-crate', 1),
      ]);
      final bottle = products.singleWhere((p) => p.id == 'prod-bottle');
      expect(bottle.name, 'Botella 650ml retornable');
      expect(bottle.isActive, isFalse);
      expect(bottle.currentStock, 0);
    });

    test('ADR-0022: emits again when a link is added or deleted', () async {
      // Arrange
      final emitted = <List<(String, int)>>[];
      final subscription = dataSource.watchPurchasableProducts().listen(
        (products) => emitted.add([
          for (final MapEntry(:key, :value)
              in products
                  .expand((product) => product.packagings)
                  .singleWhere((packaging) => packaging.id == 'pack-rum')
                  .returnables
                  .entries)
            (key, value),
        ]),
      );
      await pumpEventQueue();

      // Act
      // Written as the catalog writes, so drift tells its watchers.
      await db.customInsert(
        'INSERT INTO packaging_returnables (id, created_at, updated_at, '
        'packaging_id, returnable_product_id, quantity) VALUES '
        "('link-3', 3, 3, 'pack-rum', 'prod-bottle', 1)",
        updates: {db.packagingReturnablesTable},
      );
      await pumpEventQueue();
      await db.customUpdate(
        "UPDATE packaging_returnables SET deleted_at = 9 WHERE id = 'link-3'",
        updates: {db.packagingReturnablesTable},
      );
      await pumpEventQueue();

      // Assert
      expect(emitted, [
        <(String, int)>[],
        [('prod-bottle', 1)],
        <(String, int)>[],
      ]);
      await subscription.cancel();
    });

    test(
      'should carry the stock and the cost the preview starts from',
      () async {
        // Arrange
        await record([crate()]);

        // Act
        final products = await dataSource.watchPurchasableProducts().first;

        // Assert
        final pilsen = products.singleWhere((p) => p.id == 'prod-pilsen');
        expect(pilsen.currentStock, 24);
        expect(pilsen.averageCost, 250);
      },
    );
  });

  group('recordPurchase — BR-60, ADR-0024', () {
    test('BR-60, INV-18: writes the purchase, a line per line with the '
        "packaging's factor, and a purchase movement per line", () async {
      // Act
      final recorded = await record(
        [crate(), rum],
        documentType: PurchaseDocumentType.invoice,
        documentNumber: 'F001-123',
      );

      // Assert
      final purchase = await db.select(db.purchasesTable).getSingle();
      expect(purchase.id, recorded.purchaseId);
      expect(purchase.supplierId, isNull);
      expect(purchase.occurredAt, now());
      expect(purchase.documentType, 'invoice');
      expect(purchase.documentNumber, 'F001-123');
      expect(purchase.total, 2 * 3000 + 6 * 2400);
      expect(purchase.notes, isNull);
      expect(purchase.userId, 'user-admin');
      expect(purchase.authorizedByUserId, isNull);

      final lines = await (db.select(
        db.purchaseLinesTable,
      )..orderBy([(l) => OrderingTerm(expression: l.productId)])).get();
      expect(
        lines.map(
          (l) => (
            l.purchaseId,
            l.productId,
            l.packagingId,
            l.packagingQuantity,
            l.appliedFactor,
            l.baseQuantity,
            l.baseUnitCost,
            l.subtotal,
          ),
        ),
        [
          (
            purchase.id,
            'prod-pilsen',
            'pack-pilsen-crate',
            2,
            12,
            24,
            250,
            6000,
          ),
          (purchase.id, 'prod-rum', 'pack-rum', 6, 1, 6, 2400, 14400),
        ],
      );

      final movements = await (db.select(
        db.stockMovementsTable,
      )..orderBy([(m) => OrderingTerm(expression: m.productId)])).get();
      expect(
        movements.map(
          (m) => (
            m.productId,
            m.type,
            m.baseQuantity,
            m.packagingId,
            m.packagingQuantity,
            m.baseUnitCost,
            m.referenceType,
            m.referenceId,
            m.occurredAt,
          ),
        ),
        [
          (
            'prod-pilsen',
            'purchase',
            24,
            'pack-pilsen-crate',
            2,
            250,
            'purchase',
            purchase.id,
            now(),
          ),
          (
            'prod-rum',
            'purchase',
            6,
            'pack-rum',
            6,
            2400,
            'purchase',
            purchase.id,
            now(),
          ),
        ],
      );
      // INV-18: the cache equals the sum of the movements.
      expect(await inventory.recalculateStock(), 0);
    });

    test('BR-60: a failure in the last write keeps nothing — no purchase, '
        'line, movement, cost or outbox row', () async {
      // Arrange
      // The product's outbox row is the last thing written.
      await db.customStatement(
        'CREATE TEMP TRIGGER fail_late BEFORE INSERT ON sync_outbox '
        "WHEN NEW.entity = 'products' "
        "BEGIN SELECT RAISE(ABORT, 'late failure'); END",
      );

      // Act & Assert
      await expectLater(() => record([crate(), rum]), throwsA(isA<AppError>()));
      await expectNothingWritten();
      expect(
        (await (db.select(
          db.productsTable,
        )..where((p) => p.id.equals('prod-rum'))).getSingle()).averageCost,
        0,
      );
    });

    test('F5 step 4: the total is the sum of the subtotals, and each line '
        'brings in packs × factor', () async {
      // Act
      await record([
        crate(packs: 3, costPerPack: 3001),
        bottles(packs: 7, costPerPack: 333),
        rum,
      ]);

      // Assert
      final purchase = await db.select(db.purchasesTable).getSingle();
      final lines = await db.select(db.purchaseLinesTable).get();
      expect(purchase.total, lines.fold(0, (sum, l) => sum + l.subtotal));
      for (final line in lines) {
        expect(line.baseQuantity, line.packagingQuantity * line.appliedFactor);
      }
    });

    test(
      'BR-61: keeps two lines of the same packaging apart, and averages '
      'them together over the stock read before the first movement',
      () async {
        // Arrange
        // 14 on hand at S/ 2.50: 24 bought, 10 sold.
        await record([crate(costPerPack: 3000)]);
        await sell(10);
        final outboxBefore = await count('sync_outbox');

        // Act
        // 24 more at S/ 3.10, in two lines of one crate each.
        await record([
          crate(packs: 1, costPerPack: 3720),
          crate(packs: 1, costPerPack: 3720),
        ]);

        // Assert
        // (14 × 250 + 7,440) / 38 = 287.9. Read after the first line's
        // movement, the stock would be 26 and the cost S/ 2.79.
        expect(await pilsen(), (stock: 38, cost: 288));
        expect(await count('purchase_lines'), 3);
        // Two lines, two movements, but one cost update for the product.
        final productRows =
            await (db.select(db.syncOutboxTable)..where(
                  (o) =>
                      o.entity.equals('products') &
                      o.id.isBiggerThanValue(outboxBefore),
                ))
                .get();
        expect(productRows, hasLength(1));
      },
    );

    test('INV-20: with negative previous stock, the cost becomes the purchase '
        'cost', () async {
      // Arrange
      // −5 at S/ 3.00: 12 bought at S/ 3.00, then 17 sold.
      await record([bottles(packs: 12, costPerPack: 300)]);
      await sell(17);
      expect(await pilsen(), (stock: -5, cost: 300));

      // Act
      await record([bottles(packs: 12, costPerPack: 250)]);

      // Assert
      expect(await pilsen(), (stock: 7, cost: 250));
    });

    test('BR-61: two purchases at different prices give the weighted '
        'cost', () async {
      // Act
      await record([bottles(packs: 24, costPerPack: 250)]);
      await record([bottles(packs: 24, costPerPack: 310)]);

      // Assert
      expect(await pilsen(), (stock: 48, cost: 280));
    });

    test('BR-61: with 10 sold in between, and no cash session, the weighted '
        'cost is S/ 2.88', () async {
      // Act
      await record([bottles(packs: 24, costPerPack: 250)]);
      await sell(10);
      await record([bottles(packs: 24, costPerPack: 310)]);

      // Assert
      expect(await pilsen(), (stock: 38, cost: 288));
    });

    test('BR-61: a free purchase from zero leaves no cost, and the next paid '
        'one sets its own', () async {
      // Act & Assert
      await record([bottles(packs: 12, costPerPack: 0)]);
      expect(await pilsen(), (stock: 12, cost: 0));

      await record([bottles(packs: 12, costPerPack: 300)]);
      expect(await pilsen(), (stock: 24, cost: 300));
    });

    test('BR-61: a free purchase over a cost lowers it', () async {
      // Arrange
      await record([bottles(packs: 12, costPerPack: 300)]);

      // Act
      await record([bottles(packs: 12, costPerPack: 0)]);

      // Assert
      expect(await pilsen(), (stock: 24, cost: 150));
    });

    test('ADR-0029: the outbox gets the purchase, each line, each product '
        'with the payload the catalog writes, and each movement', () async {
      // Act
      final recorded = await record([crate(), rum]);

      // Assert
      final rows = await (db.select(
        db.syncOutboxTable,
      )..orderBy([(o) => OrderingTerm(expression: o.id)])).get();
      expect(
        rows.map((r) => (r.entity, r.operation)),
        unorderedEquals([
          ('purchases', 'insert'),
          ('purchase_lines', 'insert'),
          ('purchase_lines', 'insert'),
          ('stock_movements', 'insert'),
          ('stock_movements', 'insert'),
          ('products', 'update'),
          ('products', 'update'),
        ]),
      );
      Map<String, Object?> payloadOf(String entity, String id) => jsonDecode(
        rows.singleWhere((r) => r.entity == entity && r.entityId == id).payload,
      ) as Map<String, Object?>;

      final purchase = await db.select(db.purchasesTable).getSingle();
      expect(purchase.id, recorded.purchaseId);
      expect(
        payloadOf('purchases', purchase.id),
        PurchasesOutboxSerializer.purchase(purchase),
      );
      for (final line in await db.select(db.purchaseLinesTable).get()) {
        expect(
          payloadOf('purchase_lines', line.id),
          PurchasesOutboxSerializer.line(line),
        );
      }
      for (final product in await (db.select(
        db.productsTable,
      )..where((p) => p.id.isIn(['prod-pilsen', 'prod-rum']))).get()) {
        expect(
          payloadOf('products', product.id),
          ProductOutboxPayload.of(product),
        );
      }
    });

    test('BR-73: needs no open cash session, and moves no cash', () async {
      // Act
      await record([crate()]);

      // Assert
      expect(await count('cash_sessions'), 0);
      expect(await count('cash_movements'), 0);
    });

    test('a crate carrying returnables brings in its contents only: no '
        'empty moves', () async {
      // Act
      await record(
        [crate()],
        handed: const [
          HandedReturnable(
            returnableProductId: 'prod-bottle',
            carried: 24,
            count: 0,
          ),
          HandedReturnable(
            returnableProductId: 'prod-crate',
            carried: 2,
            count: 0,
          ),
        ],
      );

      // Assert
      final moved = await db.select(db.stockMovementsTable).get();
      expect(moved.map((m) => m.productId), ['prod-pilsen']);
      final returnables = await (db.select(
        db.productsTable,
      )..where((p) => p.id.isIn(['prod-bottle', 'prod-crate']))).get();
      expect(returnables.map((p) => p.currentStock), [0, 0]);
    });

    test('should return what changed, read from what was written, with the '
        'packagings left under cost (BR-66)', () async {
      // Arrange
      await record([bottles(packs: 24, costPerPack: 250)]);

      // Act
      // 24 more at S/ 4.30 each: the cost goes to S/ 3.40, so the crate at
      // S/ 45.00 costs S/ 40.80 and is still over; the bottle at S/ 4.50 too.
      final recorded = await record([crate(costPerPack: 5160), rum]);

      // Assert
      expect(recorded.total, 2 * 5160 + 6 * 2400);
      expect(recorded.products, [
        const PurchasedProduct(
          productId: 'prod-pilsen',
          name: 'Cerveza Pilsen 650ml retornable',
          stockBefore: 24,
          stockAfter: 48,
          costBefore: 250,
          costAfter: 340,
          underCost: [],
        ),
        const PurchasedProduct(
          productId: 'prod-rum',
          name: 'Ron Cartavio 750ml',
          stockBefore: 0,
          stockAfter: 6,
          costBefore: 0,
          costAfter: 2400,
          underCost: [],
        ),
      ]);

      // Act
      // 24 at S/ 7.00 each: (48 × 340 + 16,800) / 72 = S/ 4.60. The bottle at
      // S/ 4.50 is under it, though its S/ 0.50 chilled would cover it: the
      // surcharge never counts.
      final under = await record([crate(costPerPack: 8400)]);

      // Assert
      expect(under.products.single.underCost, const [
        PriceUnderCost(packagingName: 'Botella', price: 450, cost: 460),
        PriceUnderCost(packagingName: 'Six-pack', price: 2600, cost: 2760),
        PriceUnderCost(packagingName: 'Jaba x12', price: 4500, cost: 5520),
      ]);
    });
  });

  group('the empties handed to the supplier — BR-32', () {
    HandedReturnable handed(String id, int carried, int count) =>
        HandedReturnable(
          returnableProductId: id,
          carried: carried,
          count: count,
        );

    test(
      'BR-60, INV-18: each row above 0 takes its empties out with a '
      'purchase movement of its own, with no cost, after the lines',
      () async {
        // Act
        final recorded = await record(
          [crate()],
          handed: [handed('prod-bottle', 24, 24), handed('prod-crate', 2, 2)],
        );

        // Assert
        final movements = await (db.select(
          db.stockMovementsTable,
        )..where((m) => m.productId.isIn(['prod-bottle', 'prod-crate']))).get();
        expect(
          movements.map(
            (m) => (
              m.productId,
              m.type,
              m.baseQuantity,
              m.packagingId,
              m.packagingQuantity,
              m.baseUnitCost,
              m.referenceType,
              m.referenceId,
              m.occurredAt,
            ),
          ),
          unorderedEquals([
            (
              'prod-bottle',
              'purchase',
              -24,
              null,
              null,
              null,
              'purchase',
              recorded.purchaseId,
              now(),
            ),
            (
              'prod-crate',
              'purchase',
              -2,
              null,
              null,
              null,
              'purchase',
              recorded.purchaseId,
              now(),
            ),
          ]),
        );
        // Each movement travels (ADR-0029), and the cache follows (INV-18).
        final outboxed = await (db.select(
          db.syncOutboxTable,
        )..where((o) => o.entityId.isIn(movements.map((m) => m.id)))).get();
        expect(outboxed, hasLength(2));
        expect(await inventory.recalculateStock(), 0);
        expect(recorded.handedReturnables, const [
          HandedReturnableStock(
            productId: 'prod-bottle',
            name: 'Botella 650ml retornable',
            stockBefore: 0,
            stockAfter: -24,
          ),
          HandedReturnableStock(
            productId: 'prod-crate',
            name: 'Jaba plástica x12',
            stockBefore: 0,
            stockAfter: -2,
          ),
        ]);
      },
    );

    test(
      'a row at 0 writes nothing, and the summary does not list it',
      () async {
        // Act
        final recorded = await record(
          [crate()],
          handed: [handed('prod-bottle', 24, 20), handed('prod-crate', 2, 0)],
        );

        // Assert
        expect(await stockOf('prod-bottle'), -20);
        expect(await stockOf('prod-crate'), 0);
        expect(recorded.handedReturnables.map((r) => r.productId), [
          'prod-bottle',
        ]);
      },
    );

    test('BR-61: the contents cost the same whether the empties are handed '
        'or not', () async {
      // Act
      await record(
        [crate()],
        handed: [handed('prod-bottle', 24, 24), handed('prod-crate', 2, 2)],
      );

      // Assert
      // S/ 30.00 per crate of 12, as with nothing handed.
      expect(await pilsen(), (stock: 24, cost: 250));
    });

    test('BR-61: a returnable also bought on a line takes its cost from the '
        'line alone; the summary shows the lines, then the empties', () async {
      // Arrange
      // The bottle bought loose: "Unidad" made "Compra y venta".
      await db.customStatement(
        "UPDATE packagings SET type = 'both' WHERE id = 'pack-bottle'",
      );
      const bottles = PurchaseLine(
        productId: 'prod-bottle',
        packagingId: 'pack-bottle',
        factor: 1,
        packs: 30,
        costPerPack: 40,
      );

      // Act
      final recorded = await record(
        [crate(), bottles],
        handed: [handed('prod-bottle', 24, 24), handed('prod-crate', 2, 2)],
      );

      // Assert
      // Over the line alone: 30 at S/ 0.40. Over 30 − 24 it would be S/ 2.00.
      final bottle = await (db.select(
        db.productsTable,
      )..where((p) => p.id.equals('prod-bottle'))).getSingle();
      expect((bottle.currentStock, bottle.averageCost), (6, 40));
      final bought = recorded.products.singleWhere(
        (p) => p.productId == 'prod-bottle',
      );
      expect((bought.stockBefore, bought.stockAfter), (0, 30));
      expect(
        recorded.handedReturnables.first,
        const HandedReturnableStock(
          productId: 'prod-bottle',
          name: 'Botella 650ml retornable',
          stockBefore: 30,
          stockAfter: 6,
        ),
      );
    });

    test(
      'BR-32: the empties of an inactive returnable move all the same',
      () async {
        // Arrange
        await db.customStatement(
          "UPDATE products SET is_active = 0 WHERE id = 'prod-bottle'",
        );

        // Act
        await record(
          [crate()],
          handed: [handed('prod-bottle', 24, 24), handed('prod-crate', 2, 0)],
        );

        // Assert
        expect(await stockOf('prod-bottle'), -24);
      },
    );

    test('INV-08: a link to a deleted returnable, or a deleted link, carries '
        'nothing: the crate records without its row, and with it is '
        'refused', () async {
      for (final change in [
        "UPDATE products SET deleted_at = 9 WHERE id = 'prod-crate'",
        "UPDATE packaging_returnables SET deleted_at = 9 WHERE id = 'link-2'",
      ]) {
        // Arrange
        await db.customStatement(change);

        // Act & Assert
        await expectLater(
          () => record(
            [crate()],
            handed: [handed('prod-bottle', 24, 0), handed('prod-crate', 2, 0)],
          ),
          throwsA(
            isA<AppError>().having(
              (e) => e.message,
              'message',
              PurchasesStrings.handedChanged,
            ),
          ),
          reason: change,
        );
        await expectNothingWritten();
      }

      // Act
      await record([crate()], handed: [handed('prod-bottle', 24, 24)]);

      // Assert
      expect(await stockOf('prod-bottle'), -24);
    });

    test('a purchase whose lines carry none records with no row', () async {
      // Act
      final recorded = await record([rum], handed: const []);

      // Assert
      expect(recorded.handedReturnables, isEmpty);
      expect(await count('stock_movements'), 1);
    });

    test('INV-21, ADR-0024: a failure in the last empty moved keeps nothing '
        '— no purchase, line, movement, cost or outbox row', () async {
      // Arrange
      await db.customStatement(
        'CREATE TEMP TRIGGER fail_late BEFORE INSERT ON stock_movements '
        "WHEN NEW.product_id = 'prod-crate' "
        "BEGIN SELECT RAISE(ABORT, 'late failure'); END",
      );

      // Act & Assert
      await expectLater(
        () => record(
          [crate()],
          handed: [handed('prod-bottle', 24, 24), handed('prod-crate', 2, 2)],
        ),
        throwsA(isA<AppError>()),
      );
      await expectNothingWritten();
      expect(await stockOf('prod-bottle'), 0);
    });
  });

  group('the empties refused, and nothing written — BR-06', () {
    HandedReturnable handed(String id, int carried, int count) =>
        HandedReturnable(
          returnableProductId: id,
          carried: carried,
          count: count,
        );

    final asShown = [handed('prod-bottle', 24, 24), handed('prod-crate', 2, 2)];

    Future<void> expectRefused(
      List<HandedReturnable> rows, {
      Future<void> Function()? change,
      List<PurchaseLine>? lines,
    }) async {
      // Arrange
      await change?.call();

      // Act & Assert
      await expectLater(
        () => record(lines ?? [rum, crate()], handed: rows),
        throwsA(
          isA<AppError>()
              .having((e) => e.code, 'code', 'BR-06')
              .having(
                (e) => e.message,
                'message',
                PurchasesStrings.handedChanged,
              ),
        ),
      );
      await expectNothingWritten();
      expect(await stockOf('prod-bottle'), 0);
    }

    test('a link added after the rows were shown', () async {
      await expectRefused(
        asShown,
        change: () async {
          await db.customStatement(
            'INSERT INTO products (id, created_at, updated_at, name, '
            'category_id, is_returnable) VALUES '
            "('prod-cap', 1, 1, 'Tapa', 'cat-1', 1)",
          );
          await db.customStatement(
            'INSERT INTO packaging_returnables (id, created_at, updated_at, '
            'packaging_id, returnable_product_id, quantity) VALUES '
            "('link-3', 3, 3, 'pack-pilsen-crate', 'prod-cap', 1)",
          );
        },
      );
    });

    test('a link removed after the rows were shown', () async {
      await expectRefused(
        asShown,
        change: () => db.customStatement(
          "UPDATE packaging_returnables SET deleted_at = 9 WHERE id = 'link-2'",
        ),
      );
    });

    test('a quantity changed after the rows were shown', () async {
      await expectRefused(
        asShown,
        change: () => db.customStatement(
          "UPDATE packaging_returnables SET quantity = 6 WHERE id = 'link-1'",
        ),
      );
    });

    test('a row missing', () async {
      await expectRefused([handed('prod-bottle', 24, 24)]);
    });

    test('a row the lines do not carry', () async {
      await expectRefused([handed('prod-bottle', 6, 0)], lines: [rum]);
    });

    test('a row with another carried', () async {
      await expectRefused([
        handed('prod-bottle', 25, 24),
        handed('prod-crate', 2, 2),
      ]);
    });

    test('the same returnable twice', () async {
      await expectRefused([...asShown, handed('prod-crate', 2, 0)]);
    });
  });

  group('recordPurchase refuses, and writes nothing — BR-06', () {
    Future<void> expectRefused(
      Future<void> Function() change,
      String message, {
      PurchaseLine? line,
    }) async {
      // Arrange
      await change();

      // Act & Assert
      await expectLater(
        () => record([rum, line ?? crate()]),
        throwsA(isA<AppError>().having((e) => e.message, 'message', message)),
      );
      await expectNothingWritten();
    }

    String notBought(String product, String packaging) => AppStrings.replace(
      PurchasesStrings.packagingNotBought,
      {'product': product, 'packaging': packaging},
    );

    test('a factor changed since the line was written', () async {
      await expectRefused(
        () => db.customStatement(
          "UPDATE packagings SET factor = 10 WHERE id = 'pack-pilsen-crate'",
        ),
        AppStrings.replace(PurchasesStrings.packagingChanged, {
          'product': 'Cerveza Pilsen 650ml retornable',
          'packaging': 'Jaba x12',
        }),
      );
    });

    test('a packaging deactivated', () async {
      await expectRefused(
        () => db.customStatement(
          "UPDATE packagings SET is_active = 0 WHERE id = 'pack-pilsen-crate'",
        ),
        notBought('Cerveza Pilsen 650ml retornable', 'Jaba x12'),
      );
    });

    test('a packaging deleted', () async {
      await expectRefused(
        () => db.customStatement(
          "UPDATE packagings SET deleted_at = 9 WHERE id = 'pack-pilsen-crate'",
        ),
        notBought('Cerveza Pilsen 650ml retornable', 'Jaba x12'),
      );
    });

    test('a packaging made sale only', () async {
      await expectRefused(
        () => db.customStatement(
          "UPDATE packagings SET type = 'sale' WHERE id = 'pack-pilsen-crate'",
        ),
        notBought('Cerveza Pilsen 650ml retornable', 'Jaba x12'),
      );
    });

    test('its product deactivated', () async {
      await expectRefused(
        () => db.customStatement(
          "UPDATE products SET is_active = 0 WHERE id = 'prod-pilsen'",
        ),
        notBought('Cerveza Pilsen 650ml retornable', 'Jaba x12'),
      );
    });

    test('its product deleted', () async {
      await expectRefused(
        () => db.customStatement(
          "UPDATE products SET deleted_at = 9 WHERE id = 'prod-pilsen'",
        ),
        notBought('Cerveza Pilsen 650ml retornable', 'Jaba x12'),
      );
    });

    test('a line whose packaging is not its product\'s', () async {
      await expectRefused(
        () async {},
        notBought('Ron Cartavio 750ml', 'Jaba x12'),
        line: const PurchaseLine(
          productId: 'prod-rum',
          packagingId: 'pack-pilsen-crate',
          factor: 12,
          packs: 1,
          costPerPack: 3000,
        ),
      );
    });
  });

  group('who records — BR-115', () {
    test('an assistant authorized by the administrator records, and both '
        'are stored', () async {
      // Act
      await record(
        [crate()],
        userId: 'user-assistant',
        authorizedByUserId: 'user-admin',
      );

      // Assert
      final purchase = await db.select(db.purchasesTable).getSingle();
      expect(purchase.userId, 'user-assistant');
      expect(purchase.authorizedByUserId, 'user-admin');
    });

    test('an authorization whose administrator was deactivated meanwhile is '
        'refused, and nothing is written', () async {
      // Arrange
      // A second administrator, so INV-24 lets the first be deactivated.
      await db.customStatement(
        'INSERT INTO users (id, created_at, updated_at, name, role, pin_hash, '
        "pin_salt) VALUES ('user-admin-2', 1, 1, 'Carmen', 'admin', 'h', 's')",
      );
      await db.customStatement(
        "UPDATE users SET is_active = 0 WHERE id = 'user-admin'",
      );

      // Act & Assert
      await expectLater(
        () => record(
          [crate()],
          userId: 'user-assistant',
          authorizedByUserId: 'user-admin',
        ),
        throwsA(
          isA<AppError>().having(
            (e) => e.message,
            'message',
            PurchasesStrings.needsAdministrator,
          ),
        ),
      );
      await expectNothingWritten();
    });

    test('an authorization by someone who is not an administrator is '
        'refused', () async {
      await expectLater(
        () => record(
          [crate()],
          userId: 'user-assistant',
          authorizedByUserId: 'user-assistant',
        ),
        throwsA(isA<AppError>().having((e) => e.code, 'code', 'BR-115')),
      );
      await expectNothingWritten();
    });

    test('an assistant with no authorization is refused', () async {
      await expectLater(
        () => record([crate()], userId: 'user-assistant'),
        throwsA(isA<AppError>().having((e) => e.code, 'code', 'BR-115')),
      );
      await expectNothingWritten();
    });
  });

  group('the supplier — BR-127', () {
    Future<void> insertSupplier({String name = 'Distribuidora Demo SAC'}) =>
        db.customStatement(
          'INSERT INTO suppliers (id, created_at, updated_at, name) VALUES '
          "('supplier-1', 1, 1, '$name')",
        );

    Future<Map<String, Object?>> purchasePayload() async => jsonDecode(
      (await (db.select(
        db.syncOutboxTable,
      )..where((o) => o.entity.equals('purchases'))).getSingle()).payload,
    ) as Map<String, Object?>;

    test('the supplier chosen is stored on the purchase and in its outbox '
        'payload', () async {
      // Arrange
      await insertSupplier();

      // Act
      final recorded = await record([crate()], supplierId: 'supplier-1');

      // Assert
      final purchase = await db.select(db.purchasesTable).getSingle();
      expect(purchase.supplierId, 'supplier-1');
      expect((await purchasePayload())['supplierId'], 'supplier-1');
      expect(recorded.supplierName, 'Distribuidora Demo SAC');
    });

    test('with no supplier the purchase stores NULL, and the summary names '
        'none', () async {
      // Arrange
      await insertSupplier();

      // Act
      final recorded = await record([crate()]);

      // Assert
      final purchase = await db.select(db.purchasesTable).getSingle();
      expect(purchase.supplierId, isNull);
      expect((await purchasePayload())['supplierId'], isNull);
      expect(recorded.supplierName, isNull);
    });

    test('the name returned is the one in the table when it records, not '
        'the one the picker read', () async {
      // Arrange
      await insertSupplier();
      // Renamed after the picker read it, by an edit or a sync.
      await db.customStatement(
        "UPDATE suppliers SET name = 'Distribuidora Andina' "
        "WHERE id = 'supplier-1'",
      );

      // Act
      final recorded = await record([crate()], supplierId: 'supplier-1');

      // Assert
      expect(recorded.supplierName, 'Distribuidora Andina');
    });

    test('a supplier deleted meanwhile refuses the whole purchase, and '
        'nothing is written', () async {
      // Arrange
      await insertSupplier();
      await db.customStatement(
        "UPDATE suppliers SET deleted_at = 5 WHERE id = 'supplier-1'",
      );

      // Act & Assert
      await expectLater(
        () => record([crate(), rum], supplierId: 'supplier-1'),
        throwsA(
          isA<AppError>()
              .having((e) => e.code, 'code', 'BR-127')
              .having(
                (e) => e.message,
                'message',
                PurchasesStrings.supplierGone,
              ),
        ),
      );
      await expectNothingWritten();
    });

    test('a supplier that is not in the table refuses the whole purchase, '
        'and nothing is written', () async {
      await expectLater(
        () => record([crate(), rum], supplierId: 'supplier-unknown'),
        throwsA(
          isA<AppError>()
              .having((e) => e.code, 'code', 'BR-127')
              .having(
                (e) => e.message,
                'message',
                PurchasesStrings.supplierGone,
              ),
        ),
      );
      await expectNothingWritten();
    });
  });
}
