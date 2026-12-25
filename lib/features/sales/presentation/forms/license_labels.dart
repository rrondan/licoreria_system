import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/license/license_period.dart';
import 'package:licoreria_system/core/license/license_status.dart';
import 'package:licoreria_system/core/utils/day_label.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';

/// What Venta says of the license of this PC — BR-128.
abstract final class LicenseLabels {
  /// The notice across the top: what happens, and then what to do. `null` when
  /// there is nothing to do.
  static ({String lead, String rest})? notice(LicenseStatus status) =>
      switch (status) {
        LicenseNotRequired() || LicenseActive() => null,
        LicenseNone() => (
          lead: SalesStrings.noLicenseLead,
          rest: SalesStrings.noLicenseRest,
        ),
        LicenseExpiring(:final until, isLastDay: true) => (
          lead: SalesStrings.licenseLastDayLead,
          rest: _onDay(
            SalesStrings.licenseLastDayRest,
            LicensePeriod.lastGraceDay(until),
          ),
        ),
        LicenseExpiring(:final until) => (
          lead: _onDay(SalesStrings.licenseExpiringLead, until),
          rest: SalesStrings.licenseExpiringRest,
        ),
        LicenseGrace(:final until) => (
          lead: _onDay(SalesStrings.licenseEndedLead, until),
          rest: _onDay(
            SalesStrings.licenseGraceRest,
            LicensePeriod.lastGraceDay(until),
          ),
        ),
        LicenseExpired(:final until) => (
          lead: _onDay(SalesStrings.licenseEndedLead, until),
          rest: SalesStrings.licenseExpiredRest,
        ),
        LicenseClockBehind(:final now) => (
          lead: _onDay(SalesStrings.clockBehindLead, now),
          rest: SalesStrings.clockBehindRest,
        ),
        LicenseUnreadable() => (
          lead: SalesStrings.reasonLicenseUnreadable,
          rest: SalesStrings.licenseUnreadableRest,
        ),
      };

  /// Why Cobrar is off, or `null` when the license is not why.
  static String? reason(LicenseStatus status) => switch (status) {
    LicenseNone() || LicenseExpired() => SalesStrings.reasonNoLicense,
    LicenseClockBehind() => SalesStrings.reasonClockBehind,
    LicenseUnreadable() => SalesStrings.reasonLicenseUnreadable,
    LicenseNotRequired() ||
    LicenseActive() ||
    LicenseExpiring() ||
    LicenseGrace() => null,
  };

  static String _onDay(String text, DateTime day) =>
      AppStrings.replace(text, {'day': DayLabel.numeric(day)});
}
