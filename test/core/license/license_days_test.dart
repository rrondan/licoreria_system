import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/license/license_days.dart';
import 'package:licoreria_system/core/utils/business_day.dart';

void main() {
  DateTime december(int day) => DateTime(2026, 12, day);

  /// Loaded on the 10th.
  final start = LicenseDays.startingAt(DateTime(2026, 12, 10, 10));

  /// [days] after the app is used on each of [used].
  LicenseDays after(LicenseDays days, List<DateTime> used) =>
      used.fold(days, (days, today) => days.notedOn(today)!);

  test('BR-128: a license should start on the day before it was issued, with '
      'no day noted', () {
    expect(start, LicenseDays(leftBehind: december(9), noted: const []));
  });

  test('BR-128: a day should be left behind once two later ones were used', () {
    var days = start;
    final leftBehind = <DateTime>[];
    for (final day in [10, 11, 14, 15]) {
      days = days.notedOn(december(day))!;
      leftBehind.add(days.leftBehind);
    }

    expect(leftBehind, [december(9), december(9), december(10), december(11)]);
    expect(days.noted, [december(14), december(15)]);
  });

  test('BR-128: the same day again should change nothing', () {
    final days = after(start, [december(10), december(11)]);

    expect(days.notedOn(december(11)), days);
    expect(days.notedOn(december(11)), days);
  });

  test('BR-128: a clock one day back should not be behind', () {
    final days = after(start, [december(10), december(11), december(12)]);

    expect(
      days.notedOn(december(11)),
      LicenseDays(leftBehind: december(10), noted: [december(11)]),
    );
  });

  test('BR-128: a clock ten used days back should be behind', () {
    final days = after(start, [
      for (var day = 10; day <= 20; day++) december(day),
    ]);

    expect(days.notedOn(december(10)), isNull);
  });

  test('BR-128: the last day left behind should not be behind, nor noted', () {
    final days = after(start, [december(10), december(11), december(12)]);

    expect(
      days.notedOn(december(10)),
      LicenseDays(leftBehind: december(10), noted: const []),
    );
    expect(days.notedOn(december(9)), isNull);
  });

  test('BR-128: a clock ahead that is corrected the same day should leave '
      'nothing behind', () {
    final days = after(start, [december(10), DateTime(2030), december(10)]);

    expect(days, LicenseDays(leftBehind: december(9), noted: [december(10)]));
  });

  test('BR-128: a clock ahead for three used days, and then corrected, should '
      'be behind', () {
    final days = after(start, [
      december(10),
      DateTime(2030),
      DateTime(2030, 1, 2),
      DateTime(2030, 1, 3),
    ]);

    expect(days.leftBehind, DateTime(2030));
    expect(days.notedOn(december(11)), isNull);
  });

  test('BR-128, BR-10: a license issued and loaded after midnight should not '
      'be behind, though the business day is the one before', () {
    final now = DateTime(2026, 12, 10, 0, 30);
    final today = BusinessDay.of(
      now.millisecondsSinceEpoch,
      cutoffMinutes: 300,
    );

    expect(today, december(9));
    expect(LicenseDays.startingAt(now.toUtc()).notedOn(today), isNotNull);
  });
}
