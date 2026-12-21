import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/utils/business_day.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_period.dart';

/// The periods of the reports: a business day, a week from Monday to Sunday
/// and a month, all made of business days (BR-10).
void main() {
  ReportPeriod day(int y, int m, int d) =>
      ReportPeriod.of(ReportPeriodKind.day, DateTime(y, m, d));
  ReportPeriod week(int y, int m, int d) =>
      ReportPeriod.of(ReportPeriodKind.week, DateTime(y, m, d));
  ReportPeriod month(int y, int m, int d) =>
      ReportPeriod.of(ReportPeriodKind.month, DateTime(y, m, d));

  (DateTime, DateTime) edges(ReportPeriod period) =>
      (period.firstDay, period.lastDay);

  test('should hold one day, Monday to Sunday, or the whole month', () {
    expect(edges(day(2026, 12, 9)), (
      DateTime(2026, 12, 9),
      DateTime(2026, 12, 9),
    ));
    expect(edges(week(2026, 12, 9)), (
      DateTime(2026, 12, 7),
      DateTime(2026, 12, 13),
    ));
    expect(edges(week(2026, 12, 7)), edges(week(2026, 12, 13)));
    expect(edges(month(2026, 12, 9)), (
      DateTime(2026, 12),
      DateTime(2026, 12, 31),
    ));
    expect(edges(month(2028, 2, 10)).$2, DateTime(2028, 2, 29));
  });

  test('should go back and forward across month and year edges', () {
    expect(day(2027, 1, 1).previous, day(2026, 12, 31));
    expect(day(2026, 12, 31).next, day(2027, 1, 1));
    expect(week(2027, 1, 1).firstDay, DateTime(2026, 12, 28));
    expect(week(2027, 1, 1).previous, week(2026, 12, 21));
    expect(week(2026, 12, 28).next, week(2027, 1, 4));
    expect(month(2027, 1, 15).previous, month(2026, 12, 1));
    expect(month(2027, 1, 31).next, month(2027, 2, 1));
  });

  test('should know whether it holds a day', () {
    final period = week(2026, 12, 9);

    expect(period.holds(DateTime(2026, 12, 7)), isTrue);
    expect(period.holds(DateTime(2026, 12, 13)), isTrue);
    expect(period.holds(DateTime(2026, 12, 6)), isFalse);
    expect(period.holds(DateTime(2026, 12, 14)), isFalse);
  });

  test('should list its days up to today, oldest first', () {
    expect(week(2026, 12, 9).daysUpTo(DateTime(2026, 12, 9)), [
      DateTime(2026, 12, 7),
      DateTime(2026, 12, 8),
      DateTime(2026, 12, 9),
    ]);
    expect(week(2026, 12, 2).daysUpTo(DateTime(2026, 12, 9)), hasLength(7));
  });

  test('should move to the current period only when it was the current one '
      'and the business day changed', () {
    final monday = DateTime(2026, 12, 14);
    final sunday = DateTime(2026, 12, 13);

    expect(
      day(2026, 12, 13).rolledOver(from: sunday, to: monday),
      day(2026, 12, 14),
    );
    expect(
      week(2026, 12, 13).rolledOver(from: sunday, to: monday),
      week(2026, 12, 14),
    );
    // Still the current month.
    expect(
      month(2026, 12, 13).rolledOver(from: sunday, to: monday),
      month(2026, 12, 14),
    );
    // A past one stays.
    expect(
      day(2026, 12, 1).rolledOver(from: sunday, to: monday),
      day(2026, 12, 1),
    );
    // The same business day.
    expect(
      day(2026, 12, 13).rolledOver(from: sunday, to: sunday),
      day(2026, 12, 13),
    );
  });

  test('BR-10: with the cutoff at 05:00 the bounds put 00:30 on the 1st in the '
      'month before, and 05:00 in the new day', () {
    const cutoff = BusinessDay.defaultCutoffMinutes;
    final november = month(2026, 11, 15).bounds(cutoff);
    final december = month(2026, 12, 15).bounds(cutoff);
    final pastMidnight = DateTime(2026, 12, 1, 0, 30).millisecondsSinceEpoch;
    final atCutoff = DateTime(2026, 12, 1, 5).millisecondsSinceEpoch;

    expect(november.start, DateTime(2026, 11, 1, 5).millisecondsSinceEpoch);
    expect(november.end, atCutoff);
    expect(december.start, atCutoff);
    expect(pastMidnight >= november.start, isTrue);
    expect(pastMidnight < november.end, isTrue);
    expect(day(2026, 12, 1).bounds(cutoff).start, atCutoff);
  });

  test('should start the last 30 business days 29 days before today', () {
    expect(
      ReportPeriod.recentStart(DateTime(2026, 12, 30), 300),
      DateTime(2026, 12, 1, 5).millisecondsSinceEpoch,
    );
  });
}
