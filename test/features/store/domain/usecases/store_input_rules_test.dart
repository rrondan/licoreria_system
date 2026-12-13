import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/store/constants/store_strings.dart';
import 'package:licoreria_system/features/store/domain/usecases/store_input_rules.dart';

/// Every RUC here is made up, with its check digit worked out by hand: the sum
/// of each digit by its weight (5 4 3 2 7 6 5 4 3 2), and 11 minus what is left
/// of it over 11.
void main() {
  String? ruc(String text) =>
      StoreInputRules.ruc(text, context: 'test')?.message;

  test('BR-122: should take a RUC whose last digit checks', () {
    // 1×5 = 5, and 11 − 5 = 6.
    expect(ruc('10000000006'), isNull);
    // 1×5 + 1×6 = 11, nothing left: 11 − 0 = 11, which counts as 1.
    expect(ruc('10000100001'), isNull);
    // 1×5 + 1×7 = 12, 1 left: 11 − 1 = 10, which counts as 0.
    expect(ruc('10001000000'), isNull);
    expect(ruc(' 10000000006 '), isNull);
  });

  test('BR-122: should refuse one with a digit changed, or two '
      'swapped', () {
    expect(ruc('10000000005'), StoreStrings.rucInvalid);
    expect(ruc('10000000016'), StoreStrings.rucInvalid);
    expect(ruc('01000000006'), StoreStrings.rucInvalid);
    expect(ruc('00000000000'), StoreStrings.rucInvalid);
  });

  test('BR-122: should refuse what is not eleven digits', () {
    for (final text in ['', '1000000000', '100000000061', '1000000000A']) {
      expect(ruc(text), StoreStrings.rucLength, reason: text);
    }
  });

  test('BR-11: should offer the whole hours from 2:00 to 9:00 and no '
      'other', () {
    expect(StoreInputRules.cutoffOptions, [
      120, 180, 240, 300, 360, 420, 480, 540, //
    ]);
    expect(StoreInputRules.cutoff(300, context: 'test'), isNull);
    for (final minutes in [0, 60, 330, 600]) {
      expect(
        StoreInputRules.cutoff(minutes, context: 'test')?.code,
        'BR-11',
        reason: '$minutes',
      );
    }
  });
}
