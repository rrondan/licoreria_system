import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/core/license/license_period.dart';

part 'license_days.freezed.dart';

/// Which days a license was used on, to tell when the PC's clock was set back
/// — BR-128. Every date is a business day (ADR-0030).
///
/// A day is left behind only after **two later ones were used**. So a clock
/// that jumps ahead by mistake, and is corrected, leaves nothing behind, and
/// what that allows is a clock set back again and again by a day or two
/// (ADR-0043).
@freezed
sealed class LicenseDays with _$LicenseDays {
  const factory LicenseDays({
    /// Before this day, the clock is behind.
    required DateTime leftBehind,

    /// The days used after it, two at most, earliest first.
    required List<DateTime> noted,
  }) = _LicenseDays;

  const LicenseDays._();

  /// Those of a license just loaded. A day before the one it was issued on, by
  /// this PC's calendar, so that a developer's clock some hours ahead does not
  /// make a new license read as a clock behind.
  factory LicenseDays.startingAt(DateTime issuedAt) {
    final local = issuedAt.toLocal();
    return LicenseDays(
      leftBehind: LicensePeriod.addDays(
        DateTime(local.year, local.month, local.day),
        -1,
      ),
      noted: const [],
    );
  }

  static const int _mostNoted = 2;

  /// These days with [today] among them, equal to them when nothing changed;
  /// `null` when the clock is behind, and then there is nothing to note.
  ///
  /// The days noted after [today] go: a wrong clock made them.
  LicenseDays? notedOn(DateTime today) {
    if (today.isBefore(leftBehind)) return null;
    final days = [
      ...noted.where((day) => day.isBefore(today)),
      if (today != leftBehind) today,
    ];
    return days.length > _mostNoted
        ? LicenseDays(leftBehind: days.first, noted: days.sublist(1))
        : LicenseDays(leftBehind: leftBehind, noted: days);
  }
}
