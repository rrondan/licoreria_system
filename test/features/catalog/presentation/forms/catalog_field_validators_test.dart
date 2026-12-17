import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/stock_exit_type.dart';
import 'package:licoreria_system/features/catalog/presentation/forms/catalog_field_validators.dart';

void main() {
  test('name should be required', () {
    expect(
      CatalogFieldValidators.name('  '),
      CatalogStrings.validationNameRequired,
    );
    expect(CatalogFieldValidators.name('Pisco Quebranta'), isNull);
  });

  test('categoryName should reuse the use cases rule', () {
    expect(
      CatalogFieldValidators.categoryName(' '),
      CatalogStrings.categoryValidationNameRequired,
    );
    expect(CatalogFieldValidators.categoryName('Piscos'), isNull);
  });

  test('category should be chosen — BR-93', () {
    expect(
      CatalogFieldValidators.category(null),
      CatalogStrings.validationCategoryRequired,
    );
    expect(CatalogFieldValidators.category('category-id'), isNull);
  });

  test('price should be a valid amount', () {
    expect(
      CatalogFieldValidators.price(''),
      CatalogStrings.validationPriceInvalid,
    );
    expect(
      CatalogFieldValidators.price('abc'),
      CatalogStrings.validationPriceInvalid,
    );
    expect(CatalogFieldValidators.price('12.50'), isNull);
  });

  group('packagingPrice', () {
    test('should be required when the packaging is sold', () {
      expect(
        CatalogFieldValidators.packagingPrice('', requiresPrice: true),
        CatalogStrings.validationPriceRequiredForSale,
      );
    });

    test('may be left blank when the packaging is not sold', () {
      expect(
        CatalogFieldValidators.packagingPrice('', requiresPrice: false),
        isNull,
      );
    });

    test('should be valid whenever something is typed', () {
      expect(
        CatalogFieldValidators.packagingPrice('x', requiresPrice: false),
        CatalogStrings.validationPriceInvalid,
      );
    });
  });

  test('surcharge should be optional but valid when typed', () {
    expect(CatalogFieldValidators.surcharge(''), isNull);
    expect(CatalogFieldValidators.surcharge('1.00'), isNull);
    expect(
      CatalogFieldValidators.surcharge('-1'),
      CatalogStrings.validationSurchargeInvalid,
    );
  });

  test('factor should be a whole number, 1 or more', () {
    expect(
      CatalogFieldValidators.factor('0'),
      CatalogStrings.validationFactorInvalid,
    );
    expect(
      CatalogFieldValidators.factor('1.5'),
      CatalogStrings.validationFactorInvalid,
    );
    expect(CatalogFieldValidators.factor('12'), isNull);
  });

  test('reorderLevel should be a whole number, 0 or more', () {
    expect(
      CatalogFieldValidators.reorderLevel('-1'),
      CatalogStrings.validationReorderLevelInvalid,
    );
    expect(
      CatalogFieldValidators.reorderLevel(''),
      CatalogStrings.validationReorderLevelInvalid,
    );
    expect(CatalogFieldValidators.reorderLevel('0'), isNull);
  });

  test('returnableQuantity should be a whole number, 1 or more', () {
    expect(
      CatalogFieldValidators.returnableQuantity('0'),
      CatalogStrings.validationReturnableQuantityInvalid,
    );
    expect(CatalogFieldValidators.returnableQuantity('6'), isNull);
  });

  test('BR-120: a refused price or surcharge shows how to write it', () {
    for (final message in [
      CatalogFieldValidators.price('1.526')!,
      CatalogFieldValidators.surcharge('1.526')!,
      CatalogFieldValidators.exitAmount('1.526')!,
    ]) {
      final examples = RegExp(r'\d[\d,.]*\d')
          .allMatches(message)
          .map((match) => Money.parse(match[0]!));

      expect(examples, [1250, 152650]);
    }
  });

  test('BR-65: a count is a whole number from 0 to 99,999', () {
    for (final text in [null, '', '100000', '-1', '1.5']) {
      expect(
        CatalogFieldValidators.countedUnits(text),
        CatalogStrings.validationCountInvalid,
        reason: '$text',
      );
    }
    expect(CatalogFieldValidators.countedUnits('0'), isNull);
    expect(CatalogFieldValidators.countedUnits('99999'), isNull);
  });

  test('BR-62: an exit says its type', () {
    expect(
      CatalogFieldValidators.exitType(null),
      CatalogStrings.validationExitTypeRequired,
    );
    for (final type in StockExitType.values) {
      expect(CatalogFieldValidators.exitType(type), isNull);
    }
  });

  test('BR-62: the units of an exit are a whole number from 1 to 99,999', () {
    for (final text in [null, '', '0', '100000', '-1', '1.5', '+3']) {
      expect(
        CatalogFieldValidators.exitUnits(text),
        CatalogStrings.validationExitUnitsInvalid,
        reason: '$text',
      );
    }
    expect(CatalogFieldValidators.exitUnits('1'), isNull);
    expect(CatalogFieldValidators.exitUnits('99999'), isNull);
  });

  test('BR-62: an exit says why', () {
    for (final text in [null, '', '   ']) {
      expect(
        CatalogFieldValidators.exitReason(text),
        CatalogStrings.validationExitReasonRequired,
      );
    }
    expect(CatalogFieldValidators.exitReason('Se rompió'), isNull);
  });

  test('BR-63, BR-120: what was paid may be empty, and is an amount over zero '
      'when typed', () {
    for (final text in [null, '', '  ', '12.50', '1,526.50', '0.01']) {
      expect(CatalogFieldValidators.exitAmount(text), isNull, reason: '$text');
    }
    for (final text in ['1.526', '.', '12.50.1']) {
      expect(
        CatalogFieldValidators.exitAmount(text),
        CatalogStrings.validationExitAmountInvalid,
        reason: text,
      );
    }
    for (final text in ['0', '0.00']) {
      expect(
        CatalogFieldValidators.exitAmount(text),
        CatalogStrings.validationExitAmountZero,
        reason: text,
      );
    }
  });
}
