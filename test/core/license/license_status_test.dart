import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/license/license_days.dart';
import 'package:licoreria_system/core/license/license_status.dart';
import 'package:licoreria_system/core/utils/business_day.dart';

import '../../support/license_fixtures.dart';

void main() {
  final until = DateTime(2027, 3, 20);
  final license = buildLicense(until: until);
  final days = LicenseDays(leftBehind: DateTime(2026, 11, 30), noted: const []);

  /// The status at [now], with the cutoff at 05:00.
  LicenseStatus at(DateTime now, {LicenseDays? used}) => LicenseStatus.of(
    license,
    days: used ?? days,
    today: BusinessDay.of(now.millisecondsSinceEpoch, cutoffMinutes: 300),
    now: now,
  );

  test('BR-128: each day around the last one should have its status', () {
    for (final (day, status) in [
      (DateTime(2027, 3, 4, 10), LicenseStatus.active(until: until)),
      (
        DateTime(2027, 3, 5, 10),
        LicenseStatus.expiring(until: until, isLastDay: false),
      ),
      (
        DateTime(2027, 3, 20, 10),
        LicenseStatus.expiring(until: until, isLastDay: true),
      ),
      (DateTime(2027, 3, 21, 10), LicenseStatus.grace(until: until)),
      (DateTime(2027, 3, 27, 10), LicenseStatus.grace(until: until)),
      (
        DateTime(2027, 3, 28, 10),
        LicenseStatus.expired(until: until, now: DateTime(2027, 3, 28)),
      ),
    ]) {
      expect(at(day), status, reason: '$day');
    }
  });

  test('BR-128, BR-10: a night of sales should be of the day it started', () {
    expect(
      at(DateTime(2027, 3, 21, 0, 30)),
      LicenseStatus.expiring(until: until, isLastDay: true),
    );
    expect(at(DateTime(2027, 3, 28, 0, 30)), LicenseStatus.grace(until: until));
    expect(at(DateTime(2027, 3, 28, 5)), isA<LicenseExpired>());
  });

  test('BR-128: a clock behind should win over what the date says, and show '
      'the date of Windows', () {
    final used = LicenseDays(leftBehind: DateTime(2027, 5), noted: const []);

    expect(
      at(DateTime(2027, 1, 10, 0, 30), used: used),
      LicenseStatus.clockBehind(now: DateTime(2027, 1, 10)),
    );
    expect(at(DateTime(2027, 4, 10), used: used), isA<LicenseClockBehind>());
  });

  test('BR-128: the last day left behind should not be behind', () {
    final used = LicenseDays(
      leftBehind: DateTime(2027, 1, 10),
      noted: const [],
    );

    expect(at(DateTime(2027, 1, 10, 10), used: used), isA<LicenseActive>());
  });

  test('BR-128: it should sell until the grace is over', () {
    final today = DateTime(2027, 3, 28);

    expect(
      [
        const LicenseStatus.notRequired(),
        LicenseStatus.active(until: until),
        LicenseStatus.expiring(until: until, isLastDay: true),
        LicenseStatus.grace(until: until),
      ].map((status) => status.sells),
      everyElement(isTrue),
    );
    expect(
      [
        const LicenseStatus.unreadable(),
        const LicenseStatus.none(),
        LicenseStatus.clockBehind(now: today),
        LicenseStatus.expired(until: until, now: today),
      ].map((status) => status.sells),
      everyElement(isFalse),
    );
  });
}
