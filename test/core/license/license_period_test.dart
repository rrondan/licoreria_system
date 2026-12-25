import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/license/license_period.dart';

void main() {
  test('BR-128: months should be calendar months, and a day that the month '
      'does not have its last one', () {
    for (final (from, months, to) in [
      (DateTime(2026, 12, 25), 3, DateTime(2027, 3, 25)),
      (DateTime(2026, 12, 25), 12, DateTime(2027, 12, 25)),
      (DateTime(2026, 11, 30), 3, DateTime(2027, 2, 28)),
      (DateTime(2027, 11, 30), 3, DateTime(2028, 2, 29)),
      (DateTime(2027, 1, 31), 1, DateTime(2027, 2, 28)),
      (DateTime(2028, 2, 29), 12, DateTime(2029, 2, 28)),
    ]) {
      expect(LicensePeriod.addMonths(from, months), to, reason: '$from');
    }
  });

  test('BR-128: days should be counted by the calendar', () {
    expect(
      LicensePeriod.addDays(DateTime(2026, 12, 28), 7),
      DateTime(2027, 1, 4),
    );
    expect(LicensePeriod.addDays(DateTime(2027, 3), -1), DateTime(2027, 2, 28));
  });

  test('BR-128: the grace should be of 7 days, the last one included', () {
    expect(LicensePeriod.lastGraceDay(DateTime(2027, 3)), DateTime(2027, 3, 8));
  });
}
