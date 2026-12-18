import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/packaging_default_rule.dart';

import '../../../../support/catalog_fixtures.dart';

void main() {
  final unit = buildPackaging(id: 'unit', isDefault: false);
  final sixPack = buildPackaging(
    id: 'six',
    factor: 6,
    barcode: null,
    isDefault: false,
  );
  final crate = buildPackaging(
    id: 'crate',
    factor: 12,
    barcode: null,
    isDefault: false,
  );

  group('PackagingDefaultRule.successor', () {
    test('INV-01: should name the active packaging of smallest factor when '
        'none is the default', () {
      // Act
      final successor = PackagingDefaultRule.successor([
        crate,
        sixPack,
        unit.copyWith(isActive: false),
      ]);

      // Assert
      expect(successor?.id, 'six');
    });

    test('should name none while an active packaging is the default', () {
      // Act
      final successor = PackagingDefaultRule.successor([
        unit,
        crate.copyWith(isDefault: true),
      ]);

      // Assert
      expect(successor, isNull);
    });

    test('should not count an inactive default as one', () {
      // Act
      final successor = PackagingDefaultRule.successor([
        unit,
        crate.copyWith(isDefault: true, isActive: false),
      ]);

      // Assert
      expect(successor?.id, 'unit');
    });

    test('should skip a deleted packaging, and name none when nothing is '
        'left active', () {
      // Act
      final successors = [
        PackagingDefaultRule.successor([unit.copyWith(deletedAt: 5), crate]),
        PackagingDefaultRule.successor([unit.copyWith(isActive: false)]),
      ];

      // Assert
      expect(successors.map((p) => p?.id), ['crate', null]);
    });
  });
}
