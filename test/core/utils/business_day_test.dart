import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/utils/business_day.dart';

int _at(int day, int hour, [int minute = 0]) =>
    DateTime(2026, 12, day, hour, minute).millisecondsSinceEpoch;

void main() {
  const cutoff = BusinessDay.defaultCutoffMinutes;

  group('of — ADR-0030', () {
    test('should place a sale at 00:30 in the day before', () {
      expect(
        BusinessDay.of(_at(11, 0, 30), cutoffMinutes: cutoff),
        DateTime(2026, 12, 10),
      );
    });

    test('should place 04:59 in the day before and 05:00 in the new day', () {
      expect(
        BusinessDay.of(_at(11, 4, 59), cutoffMinutes: cutoff),
        DateTime(2026, 12, 10),
      );
      expect(
        BusinessDay.of(_at(11, 5), cutoffMinutes: cutoff),
        DateTime(2026, 12, 11),
      );
    });

    test('should follow the store cutoff, not the default', () {
      // A store that closes by 2 a.m. and sets its cutoff there.
      expect(
        BusinessDay.of(_at(11, 3), cutoffMinutes: 120),
        DateTime(2026, 12, 11),
      );
    });
  });

  group('isEarlierDay', () {
    test('should say no for the same business night across midnight', () {
      expect(
        BusinessDay.isEarlierDay(
          _at(10, 18),
          _at(11, 1),
          cutoffMinutes: cutoff,
        ),
        isFalse,
      );
    });

    test('should say yes once the cutoff has passed', () {
      expect(
        BusinessDay.isEarlierDay(
          _at(10, 18),
          _at(11, 9),
          cutoffMinutes: cutoff,
        ),
        isTrue,
      );
    });

    test('should say no for a later moment given first', () {
      expect(
        BusinessDay.isEarlierDay(
          _at(11, 9),
          _at(10, 18),
          cutoffMinutes: cutoff,
        ),
        isFalse,
      );
    });
  });

  group('daysBetween', () {
    test('should count 0 within one business day, across midnight', () {
      expect(
        BusinessDay.daysBetween(_at(10, 18), _at(11, 1), cutoffMinutes: cutoff),
        0,
      );
    });

    test('should count 1 for yesterday and 3 for three days back', () {
      expect(
        BusinessDay.daysBetween(_at(9, 10), _at(10, 9), cutoffMinutes: cutoff),
        1,
      );
      expect(
        BusinessDay.daysBetween(_at(7, 10), _at(10, 9), cutoffMinutes: cutoff),
        3,
      );
    });
  });
}
