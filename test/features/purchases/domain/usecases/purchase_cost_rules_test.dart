import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/purchases/domain/entities/price_under_cost.dart';
import 'package:licoreria_system/features/purchases/domain/usecases/purchase_cost_rules.dart';

import '../../../../support/purchases_fixtures.dart';

/// BR-61 and BR-66: what a purchase costs per unit, and what it does to the
/// product's average cost. Money is céntimos.
void main() {
  group('baseUnitCost', () {
    test('BR-61: the cost per pack over the factor, exact when it divides', () {
      expect(
        PurchaseCostRules.baseUnitCost(costPerPack: 3000, factor: 12),
        250,
      );
    });

    test('BR-61: rounds half up to the céntimo', () {
      // S/ 10.00 / 3 = 3.333…
      expect(PurchaseCostRules.baseUnitCost(costPerPack: 1000, factor: 3), 333);
      // S/ 10.01 / 2 = 5.005
      expect(PurchaseCostRules.baseUnitCost(costPerPack: 1001, factor: 2), 501);
      // S/ 0.05 / 3 = 0.0166…
      expect(PurchaseCostRules.baseUnitCost(costPerPack: 5, factor: 3), 2);
    });

    test('BR-61: a free pack costs 0 per unit', () {
      expect(PurchaseCostRules.baseUnitCost(costPerPack: 0, factor: 12), 0);
    });
  });

  test('subtotal is packs × cost per pack, exact', () {
    expect(PurchaseCostRules.subtotal(packs: 3, costPerPack: 1001), 3003);
  });

  group('averageAfter', () {
    test('BR-61: weights the stock on hand with what came in', () {
      // 14 at S/ 2.50, then 24 at S/ 3.10: 10,940 / 38 = 287.89…
      expect(
        PurchaseCostRules.averageAfter(
          stock: 14,
          averageCost: 250,
          subtotal: 24 * 310,
          baseQuantity: 24,
        ),
        288,
      );
    });

    test(
      'BR-61: with stock of zero or less, the purchase sets its own cost',
      () {
        expect(
          PurchaseCostRules.averageAfter(
            stock: -5,
            averageCost: 300,
            subtotal: 12 * 250,
            baseQuantity: 12,
          ),
          250,
        );
        expect(
          PurchaseCostRules.averageAfter(
            stock: 0,
            averageCost: 300,
            subtotal: 3000,
            baseQuantity: 12,
          ),
          250,
        );
      },
    );

    test('BR-61: an average cost of 0 is "no cost yet", so the purchase sets '
        'its own cost over counted stock', () {
      // 100 counted with no cost and 10 bought at S/ 3.00: S/ 3.00, not 0.27.
      expect(
        PurchaseCostRules.averageAfter(
          stock: 100,
          averageCost: 0,
          subtotal: 3000,
          baseQuantity: 10,
        ),
        300,
      );
    });

    test('BR-61: a free purchase over a cost above 0 lowers it', () {
      expect(
        PurchaseCostRules.averageAfter(
          stock: 12,
          averageCost: 300,
          subtotal: 0,
          baseQuantity: 12,
        ),
        150,
      );
    });

    test('BR-61: rounds the average once, half up', () {
      // (1 × 100 + 1 × 101) / 2 = 100.5
      expect(
        PurchaseCostRules.averageAfter(
          stock: 1,
          averageCost: 100,
          subtotal: 101,
          baseQuantity: 1,
        ),
        101,
      );
    });
  });

  group('costAfter — the preview of a product', () {
    test('BR-61: groups every valid line of the product, kept apart or '
        'not', () {
      // Arrange
      final product = buildPurchasableProduct(
        currentStock: 14,
        averageCost: 250,
      );
      final lines = [
        // 12 at S/ 3.10 each, then the same crate again: 24 in all.
        buildLineDraft(product: product, packs: 1, costPerPack: 3720),
        buildLineDraft(product: product, packs: 1, costPerPack: 3720),
        // Another product's line does not count.
        buildLineDraft(
          product: buildPurchasableProduct(id: 'prod-2'),
          costPerPack: 99999,
        ),
      ];

      // Act & Assert
      expect(PurchaseCostRules.costAfter(product, lines), 288);
    });

    test('leaves out a line with no packaging, no packs or no cost', () {
      // Arrange
      final product = buildPurchasableProduct(
        currentStock: 12,
        averageCost: 300,
      );
      final lines = [
        buildLineDraft(product: product, packs: 1, costPerPack: 0),
        buildLineDraft(product: product, packagingId: null),
        buildLineDraft(product: product, packs: null),
        buildLineDraft(product: product, packs: 0),
        buildLineDraft(product: product, packs: 1000000),
        buildLineDraft(product: product, costPerPack: null),
      ];

      // Act & Assert
      // Only the free crate counts: (12 × 300 + 0) / 24.
      expect(PurchaseCostRules.costAfter(product, lines), 150);
    });

    test('is null with no valid line of the product', () {
      final product = buildPurchasableProduct();
      expect(
        PurchaseCostRules.costAfter(product, [
          buildLineDraft(product: product, costPerPack: null),
        ]),
        isNull,
      );
    });
  });

  group('underCost — BR-66', () {
    final product = buildPurchasableProduct(
      packagings: [
        buildPurchasablePackaging(price: 300),
        buildPurchasablePackaging(
          id: 'six',
          name: 'Six-pack',
          factor: 6,
          price: 1900,
        ),
        buildPurchasablePackaging(
          id: 'crate',
          name: 'Jaba x12',
          factor: 12,
          price: 3500,
        ),
        // No price: bought only.
        buildPurchasablePackaging(
          id: 'box',
          name: 'Caja x24',
          factor: 24,
          price: null,
        ),
        // Inactive: not sold any more.
        buildPurchasablePackaging(
          id: 'old',
          name: 'Paquete x15',
          factor: 15,
          price: 100,
          isActive: false,
        ),
      ],
    );

    test('lists every active priced packaging whose price is under the new '
        'cost × its factor, with that cost', () {
      // Act
      final warnings = PurchaseCostRules.underCost(product, 310);

      // Assert
      expect(warnings, const [
        PriceUnderCost(packagingName: 'Unidad', price: 300, cost: 310),
        PriceUnderCost(packagingName: 'Jaba x12', price: 3500, cost: 3720),
      ]);
    });

    test('lists nothing when every price covers the cost', () {
      expect(PurchaseCostRules.underCost(product, 250), isEmpty);
    });

    test('BR-66: a price equal to the cost is not under it', () {
      expect(PurchaseCostRules.underCost(product, 300), [
        const PriceUnderCost(
          packagingName: 'Jaba x12',
          price: 3500,
          cost: 3600,
        ),
      ]);
    });

    test('warningsFor lists nothing with no valid line of the product', () {
      expect(
        PurchaseCostRules.warningsFor(product, [
          buildLineDraft(
            product: product,
            packagingId: 'crate',
            costPerPack: null,
          ),
        ]),
        isEmpty,
      );
    });

    test('warningsFor uses the cost after the valid lines', () {
      expect(
        PurchaseCostRules.warningsFor(product, [
          buildLineDraft(
            product: product,
            packagingId: 'crate',
            packs: 1,
            costPerPack: 3720,
          ),
        ]),
        const [
          PriceUnderCost(packagingName: 'Unidad', price: 300, cost: 310),
          PriceUnderCost(packagingName: 'Jaba x12', price: 3500, cost: 3720),
        ],
      );
    });
  });
}
