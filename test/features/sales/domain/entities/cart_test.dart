import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart.dart';

import '../../../../support/sales_fixtures.dart';

void main() {
  group('add', () {
    test('F1 step 4: the same packaging again increments its line', () {
      // Act
      final (cart, index) = cartOf([(rum(), 1)]).add(rum(), 2);

      // Assert
      expect(cart.lines, hasLength(1));
      expect(cart.lines.single.quantity, 3);
      expect(index, 0);
    });

    test('a different packaging of the same product is a line of its own', () {
      // Act
      final (cart, index) = cartOf([(pilsenBottle(), 1)]).add(pilsenCrate(), 1);

      // Assert
      expect(cart.lines, hasLength(2));
      expect(index, 1);
    });

    test('BR-19: a new line starts ambient', () {
      expect(cartOf([(pilsenBottle(), 1)]).lines.single.isChilled, isFalse);
    });
  });

  group('line price', () {
    test('BR-16: the surcharge is per packaging and does not scale with the '
        'factor', () {
      // Act
      final cart = cartOf([(pilsenCrate(), 2)]).toggleChilled(0);

      // Assert
      // (4500 + 300) × 2, not 4500 × 2 + 12 × 50 × 2.
      expect(cart.lines.single.subtotal, 9600);
      expect(cart.lines.single.appliedChilledSurcharge, 300);
    });

    test(
      'BR-17: a packaging that does not offer chilling ignores the toggle',
      () {
        // Act
        final cart = cartOf([(rum(), 1)]).toggleChilled(0);

        // Assert
        expect(cart.lines.single.isChilled, isFalse);
        expect(cart.total, 3200);
      },
    );

    test('BR-17: a chillable product with no surcharge does not offer it', () {
      final packaging = rum().copyWith(isChillable: true);
      expect(packaging.offersChilled, isFalse);
    });
  });

  group('deposits', () {
    test('F3b: with no empties, every returnable is charged as a deposit', () {
      // Act
      final cart = cartOf([(pilsenCrate(), 1)]);

      // Assert
      final charges = cart.depositCharges;
      expect(charges.map((c) => (c.deposit.returnableProductId, c.charged)), [
        ('prod-bottle', 12),
        ('prod-crate', 1),
      ]);
      expect(cart.depositTotal, 12 * 50 + 1000);
      expect(cart.total, 4500 + 1600);
    });

    test('BR-33: a partial exchange charges only what did not come back', () {
      // Act
      final cart = cartOf([(pilsenCrate(), 1)])
          .setExchanged(0, {'prod-bottle': 8});

      // Assert
      final bottles = cart.depositCharges.first;
      expect(bottles.carried, 12);
      expect(bottles.exchanged, 8);
      expect(bottles.charged, 4);
      expect(cart.depositTotal, 4 * 50 + 1000);
    });

    test(
      'BR-35: the same returnable on two lines makes one deposit charge',
      () {
        // Act
        final cart = cartOf([(pilsenCrate(), 1), (pilsenBottle(), 6)]);

        // Assert
        final bottles = cart.depositCharges.singleWhere(
          (c) => c.deposit.returnableProductId == 'prod-bottle',
        );
        expect(bottles.carried, 18);
        expect(cart.depositCharges, hasLength(2));
      },
    );

    test('lowering the quantity caps the empties already exchanged', () {
      // Act
      final cart = cartOf([(pilsenBottle(), 6)])
          .setExchanged(0, {'prod-bottle': 6})
          .setQuantity(0, 4);

      // Assert
      expect(cart.lines.single.exchangedFor('prod-bottle'), 4);
      expect(cart.depositTotal, 0);
    });
  });

  group('BR-23', () {
    test('counts every line of a product against its stock', () {
      final cart = cartOf([(pilsenCrate(), 1), (pilsenBottle(), 6)]);
      expect(cart.baseQuantityOf('prod-pilsen'), 18);
    });
  });

  test('remove drops the line', () {
    final cart = cartOf([(rum(), 1), (pilsenBottle(), 1)]).remove(0);
    expect(cart.lines.single.packaging.packagingId, 'pack-pilsen-unit');
  });

  test('an empty cart totals zero', () {
    expect(const Cart().total, 0);
    expect(const Cart().isEmpty, isTrue);
  });

  test('unitCount adds the quantities of every line, not the base units', () {
    final cart = cartOf([(pilsenCrate(), 2), (rum(), 3)]);
    expect(cart.unitCount, 5);
  });

  group('refreshedFrom — PR #10 review, B1', () {
    test('each line takes the price the catalog has now', () {
      // Arrange
      final cart = cartOf([(rum(), 2)]);
      final raised = rum().copyWith(price: 3500, averageCost: 2600);

      // Act
      final refreshed = cart.refreshedFrom([raised]);

      // Assert
      expect(refreshed.lines.single.packaging, raised);
      expect(refreshed.lines.single.quantity, 2);
      expect(refreshed.total, 7000);
    });

    test('empties already entered are capped at what the line now carries', () {
      // Arrange: 8 of the 12 bottles back, then the crate carries 6.
      final cart = cartOf([(pilsenCrate(), 1)])
          .setExchanged(0, {'prod-bottle': 8, 'prod-crate': 1});
      final smaller = pilsenCrate().copyWith(
        deposits: [bottleDeposit.copyWith(quantity: 6)],
      );

      // Act
      final refreshed = cart.refreshedFrom([smaller]);

      // Assert: capped at 6, and the crate it no longer carries is dropped.
      expect(refreshed.lines.single.exchanged, {'prod-bottle': 6});
    });

    test('a line the catalog no longer sells stays as it was', () {
      final cart = cartOf([(rum(), 1)]);
      expect(cart.refreshedFrom(const []), cart);
    });
  });

  test(
    'unavailableIn finds the lines whose packaging is not sold any more',
    () {
      final cart = cartOf([(rum(), 1), (pilsenBottle(), 1)]);
      expect(cart.unavailableIn([pilsenBottle()]), {0});
      expect(cart.unavailableIn([rum(), pilsenBottle()]), isEmpty);
    },
  );

  group('without — PR #10 review, suggestion 1', () {
    test('what was sold leaves; a line added while saving stays', () {
      // Arrange
      final sold = cartOf([(rum(), 1)]);
      final meanwhile = sold.add(pilsenBottle(), 2).$1;

      // Act
      final left = meanwhile.without(sold);

      // Assert
      expect(left.lines, hasLength(1));
      expect(left.lines.single.packaging, pilsenBottle());
      expect(left.lines.single.quantity, 2);
    });

    test('a line that grew while saving keeps only what it grew by', () {
      final sold = cartOf([(rum(), 1)]);
      final left = sold.add(rum(), 2).$1.without(sold);
      expect(left.lines.single.quantity, 2);
    });

    test('nothing added while saving leaves an empty cart', () {
      final sold = cartOf([(rum(), 1), (pilsenCrate(), 2)]);
      expect(sold.without(sold).isEmpty, isTrue);
    });
  });
}
