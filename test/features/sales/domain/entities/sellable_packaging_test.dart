import 'package:flutter_test/flutter_test.dart';

import '../../../../support/sales_fixtures.dart';

void main() {
  group('chargesTheSameAs — PR #10 review, B1', () {
    test('cost and stock may change; they are not charged', () {
      expect(
        pilsenCrate().chargesTheSameAs(
          pilsenCrate(currentStock: 3).copyWith(averageCost: 999),
        ),
        isTrue,
      );
    });

    test('a new price, surcharge or factor charges differently', () {
      final crate = pilsenCrate();
      expect(crate.chargesTheSameAs(crate.copyWith(price: 4600)), isFalse);
      expect(
        crate.chargesTheSameAs(crate.copyWith(chilledSurcharge: 400)),
        isFalse,
      );
      expect(crate.chargesTheSameAs(crate.copyWith(factor: 24)), isFalse);
      expect(
        crate.chargesTheSameAs(crate.copyWith(isChillable: false)),
        isFalse,
      );
    });

    test('a changed deposit charges differently, its cost does not', () {
      final crate = pilsenCrate();
      expect(
        crate.chargesTheSameAs(
          crate.copyWith(
            deposits: [
              bottleDeposit.copyWith(quantity: 12, deposit: 60),
              crateDeposit,
            ],
          ),
        ),
        isFalse,
      );
      expect(
        crate.chargesTheSameAs(
          crate.copyWith(deposits: [crate.deposits.first]),
        ),
        isFalse,
      );
      expect(
        crate.chargesTheSameAs(
          crate.copyWith(
            deposits: [
              bottleDeposit.copyWith(quantity: 12, averageCost: 1),
              crateDeposit,
            ],
          ),
        ),
        isTrue,
      );
    });
  });
}
