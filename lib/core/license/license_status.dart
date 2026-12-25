import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/core/license/license.dart';
import 'package:licoreria_system/core/license/license_days.dart';
import 'package:licoreria_system/core/license/license_period.dart';

part 'license_status.freezed.dart';

/// What the license of this PC allows right now — BR-128.
///
/// **Not a case of `SellingStatus`**, which also decides whether a tab payment
/// can be taken (BR-83): paying a tab goes on with no license.
///
/// `until` is the last business day covered. `now` is the date Windows shows,
/// which after midnight is not the business day: it is for her to check it.
@freezed
sealed class LicenseStatus with _$LicenseStatus {
  /// A demo that is not a release build.
  const factory LicenseStatus.notRequired() = LicenseNotRequired;

  /// It could not be read, and nothing was known since the app opened.
  const factory LicenseStatus.unreadable() = LicenseUnreadable;

  const factory LicenseStatus.none() = LicenseNone;

  /// Today is before a day that was already left behind.
  const factory LicenseStatus.clockBehind({required DateTime now}) =
      LicenseClockBehind;

  const factory LicenseStatus.active({required DateTime until}) = LicenseActive;

  /// From [LicensePeriod.warningDays] before the last day, to that day.
  const factory LicenseStatus.expiring({
    required DateTime until,
    required bool isLastDay,
  }) = LicenseExpiring;

  /// Past the last day, with everything still working.
  const factory LicenseStatus.grace({required DateTime until}) = LicenseGrace;

  const factory LicenseStatus.expired({
    required DateTime until,
    required DateTime now,
  }) = LicenseExpired;

  const LicenseStatus._();

  /// The one of a good [license] on the business day [today].
  factory LicenseStatus.of(
    License license, {
    required LicenseDays days,
    required DateTime today,
    required DateTime now,
  }) {
    final date = DateTime(now.year, now.month, now.day);
    final until = license.until;
    if (today.isBefore(days.leftBehind)) {
      return LicenseStatus.clockBehind(now: date);
    }
    if (today.isAfter(LicensePeriod.lastGraceDay(until))) {
      return LicenseStatus.expired(until: until, now: date);
    }
    if (today.isAfter(until)) return LicenseStatus.grace(until: until);
    if (today.isBefore(LicensePeriod.firstWarningDay(until))) {
      return LicenseStatus.active(until: until);
    }
    return LicenseStatus.expiring(until: until, isLastDay: today == until);
  }

  /// Whether a sale, and money for an external withdrawal, can be recorded.
  bool get sells => switch (this) {
    LicenseNotRequired() ||
    LicenseActive() ||
    LicenseExpiring() ||
    LicenseGrace() => true,
    LicenseUnreadable() ||
    LicenseNone() ||
    LicenseClockBehind() ||
    LicenseExpired() => false,
  };
}
