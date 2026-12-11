/// The business day a moment belongs to — ADR-0030.
///
/// `businessDay(timestamp) = localDate(timestamp − cutoff)`. The store trades
/// until about 1 a.m., so with the default cutoff of 05:00 a sale at 00:30
/// belongs to the day before. **Never group by the calendar date.**
///
/// Pure Dart, so every report and the cash close read the same rule.
abstract final class BusinessDay {
  /// `store.cutoff_hour` when no store has been set up yet: 05:00, in minutes
  /// since midnight.
  static const int defaultCutoffMinutes = 300;

  /// The local date (time zeroed) of the business day [epochMs] falls in.
  static DateTime of(int epochMs, {required int cutoffMinutes}) {
    final shifted = DateTime.fromMillisecondsSinceEpoch(epochMs)
        .subtract(Duration(minutes: cutoffMinutes));
    return DateTime(shifted.year, shifted.month, shifted.day);
  }

  /// How many business days [earlierMs] is behind [laterMs]: 0 the same day, 1
  /// the day before ("de ayer"), and so on.
  static int daysBetween(
    int earlierMs,
    int laterMs, {
    required int cutoffMinutes,
  }) {
    final earlier = of(earlierMs, cutoffMinutes: cutoffMinutes);
    final later = of(laterMs, cutoffMinutes: cutoffMinutes);
    // UTC, so a daylight-saving hour could never round a day away.
    return DateTime.utc(
      later.year,
      later.month,
      later.day,
    ).difference(DateTime.utc(earlier.year, earlier.month, earlier.day)).inDays;
  }

  /// Whether [earlierMs] falls in a business day before the one [laterMs] is in.
  static bool isEarlierDay(
    int earlierMs,
    int laterMs, {
    required int cutoffMinutes,
  }) => of(
    earlierMs,
    cutoffMinutes: cutoffMinutes,
  ).isBefore(of(laterMs, cutoffMinutes: cutoffMinutes));
}
