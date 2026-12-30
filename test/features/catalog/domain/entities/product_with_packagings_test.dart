import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_type.dart';

import '../../../../support/catalog_fixtures.dart';

void main() {
  group('matches', () {
    test('BR-08: should match on part of the product name', () {
      // Arrange
      final entry = buildEntry(
        product: buildProduct(name: 'Cerveza Pilsen 650ml retornable'),
      );

      // Act & Assert
      // A local filter over the in-memory catalog. With 50 to 70 products there is
      // no index and no need for one — the data model says the whole catalog fits
      // in memory.
      expect(entry.matches('pilsen'), isTrue);
      expect(entry.matches('650'), isTrue);
      expect(entry.matches('retornable'), isTrue);
      expect(entry.matches('cusqueña'), isFalse);
    });

    test('BR-08: should ignore case and accents', () {
      // Arrange
      final entry = buildEntry(
        product: buildProduct(name: 'Cerveza Cusqueña 620ml retornable'),
      );

      // Act & Assert
      // She types fast, at the counter. `cusquena` has to find `Cusqueña`, and
      // making her reach for the ñ key is a tax paid several times a day.
      expect(entry.matches('CUSQUEÑA'), isTrue);
      expect(entry.matches('cusquena'), isTrue);
      expect(entry.matches('CusqueNa'), isTrue);
    });

    test('BR-08: should match on a packaging barcode', () {
      // Arrange
      final entry = buildEntry(
        packagings: [buildPackaging(barcode: '7750182001019')],
      );

      // Act & Assert
      // The same field takes both, because she should not have to choose which box
      // to aim at.
      expect(entry.matches('7750182001019'), isTrue);
      expect(entry.matches('775018'), isTrue);
    });

    test('should match everything when the term is empty or blank', () {
      // Arrange
      final entry = buildEntry();

      // Act & Assert
      expect(entry.matches(''), isTrue);
      expect(entry.matches('   '), isTrue);
    });

    test('should not match a packaging with no barcode by accident', () {
      // Arrange
      final entry = buildEntry(
        product: buildProduct(name: 'Agua Cielo 625ml'),
        packagings: [buildPackaging(barcode: null)],
      );

      // Act & Assert
      // A null barcode is normal (BR-03) and must not behave like an empty string
      // that matches every query.
      expect(entry.matches('999'), isFalse);
    });
  });

  group('defaultPackaging', () {
    test('BR-05: should be the one marked default', () {
      // Arrange
      final entry = buildEntry(
        packagings: [
          buildPackaging(id: 'p1', factor: 1, isDefault: false),
          buildPackaging(id: 'p2', factor: 12, isDefault: true, barcode: null),
        ],
      );

      // Act & Assert
      // Scanning without choosing uses this one.
      expect(entry.defaultPackaging?.id, 'p2');
    });

    test('should ignore a default that is deactivated', () {
      // Arrange
      final entry = buildEntry(
        packagings: [
          buildPackaging(id: 'p1', factor: 1, isDefault: false),
          buildPackaging(
            id: 'p2',
            factor: 12,
            isDefault: true,
            isActive: false,
            barcode: null,
          ),
        ],
      );

      // Act & Assert
      // The partial unique index behind INV-01 excludes inactive rows, so an
      // inactive default does not hold the slot — and must not be offered either.
      expect(entry.defaultPackaging?.id, 'p1');
    });

    test('should fall back to the factor-1 packaging when none is marked', () {
      // Arrange
      final entry = buildEntry(
        packagings: [
          buildPackaging(id: 'p2', factor: 12, isDefault: false, barcode: null),
          buildPackaging(id: 'p1', factor: 1, isDefault: false),
        ],
      );

      // Act & Assert
      // INV-01's "at least one" half needs code and is Phase 1. Until then the read
      // path copes rather than crashes.
      expect(entry.defaultPackaging?.id, 'p1');
    });

    test('should return null when there are no packagings at all', () {
      // Arrange
      final entry = buildEntry(packagings: []);

      // Act & Assert
      // INV-02 says this cannot exist and its enforcing code is Phase 1, so the
      // type does not promise otherwise.
      expect(entry.defaultPackaging, isNull);
    });
  });

  group('countablePacks', () {
    /// A pack beside the unit every product keeps (INV-02).
    Packaging pack(
      String id,
      int factor, {
      PackagingType type = PackagingType.both,
      bool isActive = true,
    }) => buildPackaging(
      id: id,
      name: 'Caja x$factor',
      factor: factor,
      type: type,
      barcode: null,
      isDefault: false,
      isActive: isActive,
    );

    test('BR-65: should be the active packs merchandise arrives in', () {
      // Arrange
      final entry = buildEntry(
        packagings: [
          buildPackaging(),
          pack('sold', 3, type: PackagingType.sale),
          pack('both', 6),
          pack('inactive', 12, isActive: false),
          pack('bought', 20, type: PackagingType.purchase),
        ],
      );

      // Act & Assert
      expect(entry.countablePacks.map((pack) => pack.id), ['bought', 'both']);
    });

    test('BR-65: should go from the largest factor to the smallest, without an '
        'inactive pack of the same factor', () {
      // Arrange
      final entry = buildEntry(
        packagings: [
          buildPackaging(),
          pack('six', 6),
          pack('old-twelve', 12, isActive: false),
          pack('twelve', 12),
          pack('twenty', 20),
        ],
      );

      // Act & Assert
      expect(entry.countablePacks.map((pack) => pack.id), [
        'twenty',
        'twelve',
        'six',
      ]);
    });

    test('BR-65: a factor-1 packaging is never one, whatever its type or '
        'name', () {
      for (final type in PackagingType.values) {
        // Arrange
        final entry = buildEntry(
          packagings: [buildPackaging(name: 'Caja', type: type)],
        );

        // Act & Assert
        expect(entry.countablePacks, isEmpty, reason: type.name);
      }
    });

    test('BR-65: should be empty when every pack is only sold', () {
      // Arrange
      final entry = buildEntry(
        packagings: [
          buildPackaging(),
          pack('sold', 6, type: PackagingType.sale),
        ],
      );

      // Act & Assert
      expect(entry.countablePacks, isEmpty);
    });
  });

  group('structural equality', () {
    test('should compare two separately built aggregates as equal', () {
      // Arrange & Act & Assert
      // This is what makes ADR-0033's deduplication work: the comparator walks the
      // list element by element and relies on the elements comparing structurally.
      expect(buildEntry(), buildEntry());
      expect(
        buildEntry(
          packagings: [
            buildPackaging(),
            buildPackaging(id: 'p2'),
          ],
        ),
        buildEntry(
          packagings: [
            buildPackaging(),
            buildPackaging(id: 'p2'),
          ],
        ),
      );
    });

    test('should differ when one packaging field differs', () {
      // Arrange & Act & Assert
      // The failure this guards against is a price change that never reaches the
      // screen.
      expect(
        buildEntry(packagings: [buildPackaging(price: 400)]),
        isNot(buildEntry(packagings: [buildPackaging(price: 450)])),
      );
    });

    test('should differ when the packagings are in a different order', () {
      // Arrange
      final first = [buildPackaging(id: 'a'), buildPackaging(id: 'b')];
      final second = [buildPackaging(id: 'b'), buildPackaging(id: 'a')];

      // Act & Assert
      expect(
        buildEntry(packagings: first),
        isNot(buildEntry(packagings: second)),
      );
    });
  });

  group('Packaging', () {
    test('BR-16: priceWhen should add the surcharge without scaling it', () {
      // Arrange
      final crate = buildPackaging(
        factor: 12,
        price: 4500,
        chilledSurcharge: 500,
      );

      // Act & Assert
      // A chilled crate adds the crate's S/5.00, not twelve bottle surcharges.
      // Chilling is charged per operation, not per unit.
      expect(crate.priceWhen(chilled: false), 4500);
      expect(crate.priceWhen(chilled: true), 5000);
    });

    test('priceWhen should return null when the packaging has no price', () {
      // Arrange
      final purchaseOnly = buildPackaging(
        price: null,
        chilledSurcharge: null,
        type: PackagingType.purchase,
      );

      // Act & Assert
      // INV-09 allows a null price only here, and the getter has to say so rather
      // than invent a zero.
      expect(purchaseOnly.priceWhen(chilled: false), isNull);
    });

    test('BR-17: offersChilling should be false without a surcharge', () {
      // Arrange & Act & Assert
      // The Agua Cielo pack: a chillable product whose pack is not sold cold. A
      // null or zero surcharge does not offer the toggle.
      expect(buildPackaging(chilledSurcharge: null).offersChilling, isFalse);
      expect(buildPackaging(chilledSurcharge: 0).offersChilling, isFalse);
      expect(buildPackaging(chilledSurcharge: 100).offersChilling, isTrue);
    });

    test('requiresPrice should be false only for a purchase packaging', () {
      // Arrange & Act & Assert
      expect(PackagingType.purchase.requiresPrice, isFalse);
      expect(PackagingType.sale.requiresPrice, isTrue);
      expect(PackagingType.both.requiresPrice, isTrue);
    });
  });
}
