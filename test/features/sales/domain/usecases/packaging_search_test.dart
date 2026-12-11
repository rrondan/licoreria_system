import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/sales/domain/usecases/packaging_search.dart';

import '../../../../support/sales_fixtures.dart';

void main() {
  final catalog = [pilsenCrate(), pilsenBottle(), rum()];

  group('byName (BR-08)', () {
    test('should match every word, ignoring case and accents', () {
      expect(
        PackagingSearch.byName(
          catalog,
          'PILSÉN jaba',
        ).map((p) => p.packagingId),
        ['pack-pilsen-crate'],
      );
    });

    test('BR-05: the default packaging of a product comes first', () {
      expect(
        PackagingSearch.byName(catalog, 'pilsen').map((p) => p.packagingId),
        ['pack-pilsen-unit', 'pack-pilsen-crate'],
      );
    });

    test('should find nothing for a blank query', () {
      expect(PackagingSearch.byName(catalog, '   '), isEmpty);
    });

    // Eight rows fit under the field on a 768 px screen.
    test('should list at most eight', () {
      final many = [
        for (var i = 0; i < 20; i++)
          rum().copyWith(productId: 'p$i', packagingId: 'k$i'),
      ];
      expect(PackagingSearch.byName(many, 'ron'), hasLength(8));
    });
  });

  group('byBarcode', () {
    test('should find the packaging with the code', () {
      expect(PackagingSearch.byBarcode(catalog, '7751234000011'), [rum()]);
    });

    test('BR-04: should return every packaging with the code', () {
      final twice = [...catalog, rum().copyWith(packagingId: 'pack-other')];
      expect(PackagingSearch.byBarcode(twice, '7751234000011'), hasLength(2));
    });
  });
}
