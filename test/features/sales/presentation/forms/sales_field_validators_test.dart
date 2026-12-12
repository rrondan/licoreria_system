import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/presentation/forms/sales_field_validators.dart';

void main() {
  group('received', () {
    test('empty is the exact amount', () {
      expect(SalesFieldValidators.received('', total: 3200), isNull);
    });

    test('below the total is refused', () {
      expect(
        SalesFieldValidators.received('31.99', total: 3200),
        SalesStrings.receivedTooLow,
      );
    });

    test('the total or more is accepted', () {
      expect(SalesFieldValidators.received('32', total: 3200), isNull);
      expect(SalesFieldValidators.received('50', total: 3200), isNull);
    });

    test('something that is not an amount is refused', () {
      expect(
        SalesFieldValidators.received('3..2', total: 3200),
        SalesStrings.amountInvalid,
      );
    });
  });

  test('a part of a mixed payment may be empty', () {
    expect(SalesFieldValidators.part(''), isNull);
    expect(SalesFieldValidators.part('12.50'), isNull);
    expect(SalesFieldValidators.part('1..'), SalesStrings.amountInvalid);
  });

  test('a quantity is at least 1', () {
    expect(SalesFieldValidators.quantity('0'), SalesStrings.quantityInvalid);
    expect(SalesFieldValidators.quantity('3'), isNull);
  });

  test('BR-33: no more empties than the line carries', () {
    expect(SalesFieldValidators.exchanged('12', carried: 12), isNull);
    expect(
      SalesFieldValidators.exchanged('13', carried: 12),
      SalesStrings.exchangeTooMany,
    );
    expect(SalesFieldValidators.exchanged('0', carried: 12), isNull);
  });

  test('amountOf reads an empty field as zero', () {
    expect(SalesFieldValidators.amountOf(''), 0);
    expect(SalesFieldValidators.amountOf('12.5'), 1250);
  });

  test('INV-13: a void needs a reason', () {
    expect(
      SalesFieldValidators.voidReason('  '),
      SalesStrings.voidReasonRequired,
    );
    expect(SalesFieldValidators.voidReason('Se arrepintió'), isNull);
  });

  test('BR-120: the refusal shows how to write an amount, both separators', () {
    final examples = RegExp(r'\d[\d,.]*\d')
        .allMatches(SalesFieldValidators.part('1.526')!)
        .map((match) => Money.parse(match[0]!));

    expect(examples, [1250, 152650]);
  });
}
