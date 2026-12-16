import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';
import 'package:licoreria_system/features/purchases/presentation/forms/purchase_line_input.dart';

import '../../../../support/purchases_fixtures.dart';

void main() {
  final product = buildPurchasableProduct();
  final crate = product.packagings.singleWhere((p) => p.id == 'pack-crate');

  PurchaseLineInput line({
    bool withPackaging = true,
    String packs = '',
    String cost = '',
  }) => PurchaseLineInput(
    key: 0,
    product: product,
    packaging: withPackaging ? crate : null,
    packsText: packs,
    costText: cost,
  );

  group('F5 2d: what a line shows as she types', () {
    test('the units, the cost per unit and the subtotal', () {
      final typed = line(packs: '2', cost: '30.10');

      expect(typed.units, 24);
      // 3010 / 12 = 250.8
      expect(typed.costPerUnit, 251);
      expect(typed.subtotal, 6020);
      expect(typed.draft.packs, 2);
      expect(typed.draft.costPerPack, 3010);
    });

    test('nothing it cannot compute yet', () {
      final typed = line(withPackaging: false, cost: '3');

      expect(typed.units, isNull);
      expect(typed.costPerUnit, isNull);
      expect(typed.subtotal, isNull);
    });
  });

  group('BR-119, BR-120: what each field says is wrong', () {
    test('empty fields ask for what is missing', () {
      expect(line(withPackaging: false).errors, (
        packaging: PurchasesStrings.packagingRequired,
        packs: PurchasesStrings.packsRequired,
        cost: PurchasesStrings.costRequired,
        subtotal: null,
      ));
    });

    test('a cost typed but not an amount is not taken for an empty one', () {
      expect(
        line(packs: '1', cost: '12.5.0').errors.cost,
        PurchasesStrings.amountInvalid,
      );
    });

    test('BR-120: a cost over the cap is not an amount', () {
      expect(
        line(packs: '1', cost: '1,000,000').errors.cost,
        PurchasesStrings.amountInvalid,
      );
    });

    test('a free pack is a cost', () {
      expect(line(packs: '1', cost: '0').hasErrors, isFalse);
    });

    test('BR-119: zero packs, and more than 999,999, are refused', () {
      expect(
        line(packs: '0', cost: '1').errors.packs,
        PurchasesStrings.packsRequired,
      );
      expect(
        line(packs: '1000000', cost: '1').errors.packs,
        PurchasesStrings.packsTooMany,
      );
    });

    test('a subtotal over the cap is refused on its own', () {
      final errors = line(packs: '2', cost: '999,999.99').errors;

      expect(errors.packs, isNull);
      expect(errors.cost, isNull);
      expect(errors.subtotal, PurchasesStrings.subtotalTooLarge);
    });
  });
}
