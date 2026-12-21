import 'package:freezed_annotation/freezed_annotation.dart';

part 'report_period.freezed.dart';

/// How long a period of the reports is.
enum ReportPeriodKind { day, week, month }

/// The business days a report covers: one, a week from Monday to Sunday, or a
/// month. Every day here is a business day (ADR-0030), as a local date with no
/// time.
@freezed
sealed class ReportPeriod with _$ReportPeriod {
  const factory ReportPeriod({
    required ReportPeriodKind kind,
    required DateTime firstDay,
    required DateTime lastDay,
  }) = _ReportPeriod;

  const ReportPeriod._();

  /// The period of [kind] that holds the business day [day].
  static ReportPeriod of(ReportPeriodKind kind, DateTime day) {
    final (first, last) = switch (kind) {
      ReportPeriodKind.day => (_add(day, 0), _add(day, 0)),
      ReportPeriodKind.week => (
        _add(day, DateTime.monday - day.weekday),
        _add(day, DateTime.sunday - day.weekday),
      ),
      ReportPeriodKind.month => (
        DateTime(day.year, day.month),
        DateTime(day.year, day.month + 1, 0),
      ),
    };
    return ReportPeriod(kind: kind, firstDay: first, lastDay: last);
  }

  /// The days back "Sin movimiento" looks, today included.
  static const int recentDays = 30;

  /// The first instant of the last [recentDays] business days up to [today].
  static int recentStart(DateTime today, int cutoffMinutes) =>
      _startOf(_add(today, 1 - recentDays), cutoffMinutes);

  ReportPeriod get previous => of(kind, _add(firstDay, -1));

  ReportPeriod get next => of(kind, _add(lastDay, 1));

  bool holds(DateTime day) => !day.isBefore(firstDay) && !day.isAfter(lastDay);

  /// Its business days up to [today], oldest first.
  List<DateTime> daysUpTo(DateTime today) {
    final last = today.isBefore(lastDay) ? today : lastDay;
    return [
      for (var day = firstDay; !day.isAfter(last); day = _add(day, 1)) day,
    ];
  }

  /// What to show once the business day went from [from] to [to]: a period
  /// that was the current one gives way to the current one, any other stays.
  ReportPeriod rolledOver({required DateTime from, required DateTime to}) =>
      from != to && holds(from) ? of(kind, to) : this;

  /// The instants it covers, in epoch milliseconds: from [start], included, to
  /// [end], excluded. A business day starts at the store's cutoff, so this is
  /// never the calendar date.
  ({int start, int end}) bounds(int cutoffMinutes) => (
    start: _startOf(firstDay, cutoffMinutes),
    end: _startOf(_add(lastDay, 1), cutoffMinutes),
  );

  static int _startOf(DateTime day, int cutoffMinutes) => DateTime(
    day.year,
    day.month,
    day.day,
    0,
    cutoffMinutes,
  ).millisecondsSinceEpoch;

  /// Calendar arithmetic, so no clock change can shift a day.
  static DateTime _add(DateTime day, int days) =>
      DateTime(day.year, day.month, day.day + days);
}
