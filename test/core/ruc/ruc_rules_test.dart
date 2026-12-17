import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/ruc/ruc_rules.dart';

/// Every RUC here is made up, with its check digit worked out by hand: the sum
/// of each digit by its weight (5 4 3 2 7 6 5 4 3 2), and 11 minus what is left
/// of it over 11.
void main() {
  String? ruc(String text) => RucRules.ruc(text, context: 'test')?.message;

  test('BR-122: should take a RUC whose last digit checks', () {
    // 1×5 = 5, and 11 − 5 = 6.
    expect(ruc('10000000006'), isNull);
    // 1×5 + 1×6 = 11, nothing left: 11 − 0 = 11, which counts as 1.
    expect(ruc('10000100001'), isNull);
    // 1×5 + 1×7 = 12, 1 left: 11 − 1 = 10, which counts as 0.
    expect(ruc('10001000000'), isNull);
    expect(ruc(' 10000000006 '), isNull);
    // 2×5 = 10, 10 left: 11 − 10 = 1. The demo supplier's RUC.
    expect(ruc('20000000001'), isNull);
  });

  test('BR-122: should refuse one with a digit changed, or two '
      'swapped', () {
    expect(ruc('10000000005'), AppStrings.rucInvalid);
    expect(ruc('10000000016'), AppStrings.rucInvalid);
    expect(ruc('01000000006'), AppStrings.rucInvalid);
    // Nothing left: 11 − 0 = 11, which counts as 1, not 0.
    expect(ruc('00000000000'), AppStrings.rucInvalid);
  });

  test('BR-122: should refuse what is not eleven digits', () {
    for (final text in ['', '1000000000', '100000000061', '1000000000A']) {
      expect(ruc(text), AppStrings.rucLength, reason: text);
    }
  });

  test('BR-122: should carry its code, and a RUC is eleven digits', () {
    expect(RucRules.ruc('123', context: 'test')?.code, 'BR-122');
    expect(RucRules.length, 11);
  });
}
