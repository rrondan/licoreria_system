import 'package:flutter_test/flutter_test.dart';

import '../../../../support/catalog_fixtures.dart';

void main() {
  group('needsRestock — BR-64', () {
    test('should flag an active product at its reorder level', () {
      // Arrange
      final product = buildProduct(currentStock: 12, reorderLevel: 12);

      // Act & Assert
      expect(product.needsRestock, isTrue);
    });

    test('should flag zero and negative stock, which BR-23 allows', () {
      expect(
        buildProduct(currentStock: 0, reorderLevel: 6).needsRestock,
        isTrue,
      );
      expect(
        buildProduct(currentStock: -2, reorderLevel: 6).needsRestock,
        isTrue,
      );
    });

    test('should not flag stock above the reorder level', () {
      expect(
        buildProduct(currentStock: 13, reorderLevel: 12).needsRestock,
        isFalse,
      );
    });

    test('should not flag an inactive product, however low its stock', () {
      // Nobody restocks what the store has stopped selling.
      expect(
        buildProduct(
          currentStock: 0,
          reorderLevel: 12,
          isActive: false,
        ).needsRestock,
        isFalse,
      );
    });
  });
}
