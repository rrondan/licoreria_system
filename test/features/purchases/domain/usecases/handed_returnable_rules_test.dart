import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchasable_product.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_line_draft.dart';
import 'package:licoreria_system/features/purchases/domain/usecases/handed_returnable_rules.dart';

import '../../../../support/purchases_fixtures.dart';

/// The empties the lines of a purchase carry, and what she may hand — BR-31,
/// BR-33, BR-23.
void main() {
  const crateLinks = {'prod-bottle': 12, 'prod-crate': 1};

  final bottle = buildPurchasableProduct(
    id: 'prod-bottle',
    name: 'Botella 650ml retornable',
    currentStock: 30,
    packagings: [buildPurchasablePackaging(id: 'pack-bottle')],
  );
  final plasticCrate = buildPurchasableProduct(
    id: 'prod-crate',
    name: 'Jaba plástica x12',
    currentStock: 4,
    packagings: [buildPurchasablePackaging(id: 'pack-crate-unit')],
  );

  PurchasableProduct beer(String id, String name) => buildPurchasableProduct(
    id: id,
    name: name,
    packagings: [
      buildPurchasablePackaging(
        id: '$id-unit',
        returnables: const {'prod-bottle': 1},
      ),
      buildPurchasablePackaging(
        id: '$id-crate',
        name: 'Jaba x12',
        factor: 12,
        barcode: null,
        returnables: crateLinks,
      ),
    ],
  );

  final pilsen = beer('prod-pilsen', 'Cerveza Pilsen 650ml');
  final cusquena = beer('prod-cusquena', 'Cerveza Cusqueña 620ml');
  final rum = buildPurchasableProduct(
    id: 'prod-rum',
    name: 'Ron Cartavio 750ml',
    packagings: [buildPurchasablePackaging(id: 'prod-rum-unit')],
  );
  final catalog = [bottle, plasticCrate, pilsen, cusquena, rum];

  PurchaseLineDraft line(
    PurchasableProduct product, {
    String? packagingId,
    int? packs = 1,
  }) => buildLineDraft(
    product: product,
    packagingId: packagingId ?? '${product.id}-crate',
    packs: packs,
  );

  List<(String, String, int)> carried(
    List<PurchaseLineDraft> lines, [
    List<PurchasableProduct>? products,
  ]) => [
    for (final row in HandedReturnableRules.carried(lines, products ?? catalog))
      (row.productId, row.name, row.carried),
  ];

  group('carried — BR-31', () {
    test('sums each returnable over every line: five crates of Pilsen and '
        'three of Cusqueña carry 96 bottles and 8 crates', () {
      expect(carried([line(pilsen, packs: 5), line(cusquena, packs: 3)]), [
        ('prod-bottle', 'Botella 650ml retornable', 96),
        ('prod-crate', 'Jaba plástica x12', 8),
      ]);
    });

    test('a line with none carries nothing, and no line gives no row', () {
      expect(carried([line(rum, packagingId: 'prod-rum-unit')]), isEmpty);
      expect(carried(const []), isEmpty);
    });

    test("follows each returnable's first line, and the link order within "
        'a line; removing the first line orders them again', () {
      // Arrange
      final crateOnly = buildPurchasableProduct(
        id: 'prod-crates',
        name: 'Jaba vacía de reparto',
        packagings: [
          buildPurchasablePackaging(
            id: 'prod-crates-crate',
            returnables: const {'prod-crate': 1},
          ),
        ],
      );
      final products = [...catalog, crateOnly];
      final first = line(crateOnly, packs: 2);
      final second = line(pilsen, packs: 1);

      // Act & Assert
      expect(carried([first, second], products), [
        ('prod-crate', 'Jaba plástica x12', 3),
        ('prod-bottle', 'Botella 650ml retornable', 12),
      ]);
      expect(carried([second], products), [
        ('prod-bottle', 'Botella 650ml retornable', 12),
        ('prod-crate', 'Jaba plástica x12', 1),
      ]);
    });

    test('BR-01: a line counts only with its packaging chosen and its packs '
        'from 1 to 999,999; its cost does not matter', () {
      expect(carried([line(pilsen, packs: 2).copyWith(costPerPack: null)]), [
        ('prod-bottle', 'Botella 650ml retornable', 24),
        ('prod-crate', 'Jaba plástica x12', 2),
      ]);
      for (final refused in [
        line(pilsen).copyWith(packaging: null),
        line(pilsen, packs: null),
        line(pilsen, packs: 0),
        line(pilsen, packs: 1000000),
      ]) {
        expect(carried([refused]), isEmpty, reason: '$refused');
      }
    });

    test('a returnable whose lines add nothing is not listed', () {
      // The bottle's only line has no packs yet; the crate's has.
      final unitWithoutPacks = line(
        pilsen,
        packagingId: 'prod-pilsen-unit',
        packs: null,
      );
      final crateOnly = buildPurchasableProduct(
        id: 'prod-crates',
        packagings: [
          buildPurchasablePackaging(
            id: 'prod-crates-crate',
            returnables: const {'prod-crate': 1},
          ),
        ],
      );

      expect(carried([unitWithoutPacks]), isEmpty);
      expect(
        carried(
          [unitWithoutPacks, line(crateOnly, packs: 2)],
          [...catalog, crateOnly],
        ),
        [('prod-crate', 'Jaba plástica x12', 2)],
      );
    });

    test("reads the links from the line's refreshed product, not from the "
        'packaging as it was chosen', () {
      // Arrange
      // Chosen before the crate carried anything; the catalog has since
      // linked its bottles.
      final chosenBefore = buildPurchasablePackaging(
        id: 'prod-pilsen-crate',
        name: 'Jaba x12',
        factor: 12,
      );
      final refreshed = line(
        pilsen,
        packs: 2,
      ).copyWith(packaging: chosenBefore);

      // Act & Assert
      expect(carried([refreshed]), [
        ('prod-bottle', 'Botella 650ml retornable', 24),
        ('prod-crate', 'Jaba plástica x12', 2),
      ]);
    });

    test("a packaging no longer in its product's list carries nothing", () {
      // Arrange
      final gone = line(pilsen, packs: 2).copyWith(
        product: pilsen.copyWith(
          packagings: [
            pilsen.packagings.singleWhere((p) => p.id == 'prod-pilsen-unit'),
          ],
        ),
      );

      // Act & Assert
      expect(carried([gone]), isEmpty);
    });
  });

  group('stockFor and overStock — BR-23', () {
    test("is the returnable's stock on hand with no line of it", () {
      expect(
        HandedReturnableRules.stockFor('prod-bottle', [
          line(pilsen, packs: 5),
        ], catalog),
        30,
      );
    });

    test('adds the units of the lines that buy the returnable itself and '
        'count', () {
      // Arrange
      final bought = buildPurchasableProduct(
        id: 'prod-bottle',
        name: 'Botella 650ml retornable',
        currentStock: 30,
        packagings: [
          buildPurchasablePackaging(id: 'pack-bottle'),
          buildPurchasablePackaging(
            id: 'pack-bottle-dozen',
            name: 'Docena',
            factor: 12,
          ),
        ],
      );
      final products = [bought, plasticCrate, pilsen];

      // Act
      final stock = HandedReturnableRules.stockFor('prod-bottle', [
        line(pilsen, packs: 5),
        buildLineDraft(
          product: bought,
          packagingId: 'pack-bottle-dozen',
          packs: 2,
        ),
        buildLineDraft(product: bought, packagingId: 'pack-bottle', packs: 0),
      ], products);

      // Assert
      expect(stock, 30 + 24);
    });

    test('warns only above 0 and above the stock', () {
      expect(HandedReturnableRules.overStock(count: 0, stock: -5), isFalse);
      expect(HandedReturnableRules.overStock(count: 30, stock: 30), isFalse);
      expect(HandedReturnableRules.overStock(count: 31, stock: 30), isTrue);
      expect(HandedReturnableRules.overStock(count: 1, stock: 0), isTrue);
    });
  });
}
