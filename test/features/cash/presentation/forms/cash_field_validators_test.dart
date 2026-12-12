import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/cash/constants/cash_strings.dart';
import 'package:licoreria_system/features/cash/presentation/forms/cash_field_validators.dart';

void main() {
  group('positiveAmount', () {
    test('should accept an amount above zero', () {
      expect(CashFieldValidators.positiveAmount('12.50'), isNull);
    });

    test('should ask for an amount when the field is empty', () {
      expect(
        CashFieldValidators.positiveAmount(''),
        CashStrings.validationAmountInvalid,
      );
      expect(
        CashFieldValidators.positiveAmount(null),
        CashStrings.validationAmountInvalid,
      );
    });

    test('should refuse text that is not an amount', () {
      expect(
        CashFieldValidators.positiveAmount('5..0'),
        CashStrings.validationAmountInvalid,
      );
    });

    test('BR-70: should refuse zero', () {
      expect(
        CashFieldValidators.positiveAmount('0'),
        CashStrings.validationAmountPositive,
      );
    });
  });

  group('countedAmount', () {
    test('BR-78: should accept zero, an empty drawer is a count', () {
      expect(CashFieldValidators.countedAmount('0'), isNull);
    });

    test('should ask for the count when the field is empty', () {
      expect(
        CashFieldValidators.countedAmount(' '),
        CashStrings.validationAmountInvalid,
      );
    });
  });

  group('reason', () {
    test('should accept a reason', () {
      expect(CashFieldValidators.reason('Pago al proveedor'), isNull);
    });

    test('BR-73: should refuse blank text', () {
      expect(
        CashFieldValidators.reason('   '),
        CashStrings.validationReasonRequired,
      );
      expect(
        CashFieldValidators.reason(null),
        CashStrings.validationReasonRequired,
      );
    });
  });

  test('BR-120: the refusal shows how to write an amount, both separators', () {
    final examples = RegExp(r'\d[\d,.]*\d')
        .allMatches(CashFieldValidators.positiveAmount('1.526')!)
        .map((match) => Money.parse(match[0]!));

    expect(examples, [1250, 152650]);
  });
}
