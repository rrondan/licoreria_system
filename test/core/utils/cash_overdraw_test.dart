import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/utils/cash_overdraw.dart';

void main() {
  test('BR-77: more than the expected cash exceeds it', () {
    expect(CashOverdraw.exceeds(outgoing: 5001, expected: 5000), isTrue);
  });

  test('all of the expected cash, or less, does not', () {
    expect(CashOverdraw.exceeds(outgoing: 5000, expected: 5000), isFalse);
    expect(CashOverdraw.exceeds(outgoing: 100, expected: 5000), isFalse);
  });

  test('nothing going out never exceeds, even a drawer already short', () {
    expect(CashOverdraw.exceeds(outgoing: 0, expected: -200), isFalse);
  });
}
