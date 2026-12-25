import 'dart:math';

/// The days of a license — BR-128. Every date is local, with no time.
///
/// By the calendar and never with a `Duration`: a day is not always 24 hours.
abstract final class LicensePeriod {
  /// It warns from this many days before the last day.
  static const int warningDays = 15;

  /// The days after the last one with everything still working.
  static const int gracePeriod = 7;

  static DateTime addDays(DateTime day, int days) =>
      DateTime(day.year, day.month, day.day + days);

  static DateTime lastGraceDay(DateTime until) => addDays(until, gracePeriod);

  static DateTime firstWarningDay(DateTime until) =>
      addDays(until, -warningDays);

  /// [months] calendar months after [day]. A day that the month does not have
  /// becomes its last one.
  static DateTime addMonths(DateTime day, int months) {
    final lastOfMonth = DateTime(day.year, day.month + months + 1, 0).day;
    return DateTime(day.year, day.month + months, min(day.day, lastOfMonth));
  }
}
