import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/purchases/domain/usecases/purchase_search.dart';

import '../../../../support/purchases_fixtures.dart';

/// Finding what arrived — BR-03, BR-04, BR-08. A unit is scanned from the
/// pack, and the packaging is chosen on the line.
void main() {
  final pilsen = buildPurchasableProduct(
    id: 'pilsen',
    name: 'Cerveza Pilsen 650ml',
    packagings: [
      buildPurchasablePackaging(id: 'pilsen-unit', barcode: '111111'),
      buildPurchasablePackaging(
        id: 'pilsen-crate',
        name: 'Jaba x12',
        factor: 12,
        barcode: '222222',
        price: null,
      ),
      buildPurchasablePackaging(
        id: 'pilsen-six',
        name: 'Six-pack',
        factor: 6,
        barcode: '333333',
        isPurchaseType: false,
        price: 1900,
      ),
      buildPurchasablePackaging(
        id: 'pilsen-old',
        name: 'Paquete x15',
        factor: 15,
        barcode: '444444',
        isActive: false,
      ),
    ],
  );
  final inactive = buildPurchasableProduct(
    id: 'inactive',
    name: 'Ron Cartavio Negro',
    isActive: false,
    packagings: [buildPurchasablePackaging(id: 'ron-unit', barcode: '555555')],
  );
  final saleOnly = buildPurchasableProduct(
    id: 'sale-only',
    name: 'Agua San Luis',
    packagings: [
      buildPurchasablePackaging(
        id: 'agua-unit',
        barcode: '666666',
        isPurchaseType: false,
      ),
    ],
  );
  final catalog = [pilsen, inactive, saleOnly];

  group('byBarcode', () {
    // INV-04 keeps this out of the database; the search is the second line,
    // for a code written by another path (BR-04).
    test('BR-04: a code on more than one packaging is reported, and adds '
        'nothing', () {
      // Arrange
      final twice = [
        ...catalog,
        buildPurchasableProduct(
          id: 'other',
          packagings: [buildPurchasablePackaging(id: 'x', barcode: '111111')],
        ),
      ];

      // Act & Assert
      expect(
        PurchaseSearch.byBarcode(twice, '111111'),
        const PurchaseLookup.duplicate(),
      );
    });

    test('an unknown code is unknown', () {
      expect(
        PurchaseSearch.byBarcode(catalog, '999999'),
        const PurchaseLookup.unknown(),
      );
    });

    test("a deleted product's code is unknown: the catalog it searches has "
        'no deleted product', () {
      // The stream leaves deleted products out (the datasource's test), so
      // its codes are on nothing.
      expect(
        PurchaseSearch.byBarcode([pilsen], '555555'),
        const PurchaseLookup.unknown(),
      );
    });

    test('an inactive product adds nothing', () {
      expect(
        PurchaseSearch.byBarcode(catalog, '555555'),
        PurchaseLookup.inactive(inactive),
      );
    });

    test(
      'an active product with no active purchase packaging adds nothing',
      () {
        expect(
          PurchaseSearch.byBarcode(catalog, '666666'),
          PurchaseLookup.noPurchasePackaging(saleOnly),
        );
      },
    );

    test('BR-03: the scanned packaging is chosen when it is active and '
        'bought in', () {
      expect(
        PurchaseSearch.byBarcode(catalog, '222222'),
        PurchaseLookup.found(product: pilsen, packaging: pilsen.packagings[1]),
      );
    });

    test('a sale-only packaging scanned leaves the line with none chosen', () {
      expect(
        PurchaseSearch.byBarcode(catalog, '333333'),
        PurchaseLookup.found(product: pilsen, packaging: null),
      );
    });

    test('an inactive packaging scanned leaves the line with none chosen', () {
      expect(
        PurchaseSearch.byBarcode(catalog, '444444'),
        PurchaseLookup.found(product: pilsen, packaging: null),
      );
    });

    test('BR-03: with exactly one purchase packaging, it is chosen on its '
        'own', () {
      // Arrange
      final single = buildPurchasableProduct(
        id: 'single',
        packagings: [
          buildPurchasablePackaging(
            id: 'single-unit',
            barcode: '777777',
            isPurchaseType: false,
          ),
          buildPurchasablePackaging(
            id: 'single-box',
            name: 'Caja x24',
            factor: 24,
            barcode: null,
            price: null,
          ),
        ],
      );

      // Act & Assert
      expect(
        PurchaseSearch.byBarcode([single], '777777'),
        PurchaseLookup.found(product: single, packaging: single.packagings[1]),
      );
    });
  });

  group('byName', () {
    test('BR-08: lists only active products whose name holds every word', () {
      expect(PurchaseSearch.byName(catalog, 'pilsen'), [pilsen]);
      expect(PurchaseSearch.byName(catalog, 'cartavio'), isEmpty);
    });

    test('lists nothing for a blank query', () {
      expect(PurchaseSearch.byName(catalog, '  '), isEmpty);
    });
  });

  group('forProduct — a name chosen from the list', () {
    test('leaves the packaging unchosen when there are several', () {
      expect(
        PurchaseSearch.forProduct(pilsen),
        PurchaseLookup.found(product: pilsen, packaging: null),
      );
    });

    test('adds nothing for a product with no purchase packaging', () {
      expect(
        PurchaseSearch.forProduct(saleOnly),
        PurchaseLookup.noPurchasePackaging(saleOnly),
      );
    });

    test('adds nothing for an inactive product', () {
      expect(
        PurchaseSearch.forProduct(inactive),
        PurchaseLookup.inactive(inactive),
      );
    });
  });

  test('BR-03: the picker lists the active purchase packagings by factor '
      '(INV-03 keeps two active ones from sharing it)', () {
    // Arrange
    final product = buildPurchasableProduct(
      packagings: [
        buildPurchasablePackaging(id: 'c', name: 'Caja x24', factor: 24),
        buildPurchasablePackaging(id: 'b', name: 'Jaba x12', factor: 12),
        buildPurchasablePackaging(id: 'a', name: 'Unidad', factor: 1),
        buildPurchasablePackaging(
          id: 's',
          name: 'Six',
          factor: 6,
          isPurchaseType: false,
        ),
        buildPurchasablePackaging(
          id: 'o',
          name: 'Old',
          factor: 2,
          isActive: false,
        ),
      ],
    );

    // Act & Assert
    expect(product.purchasePackagings.map((p) => p.id), ['a', 'b', 'c']);
  });
}
