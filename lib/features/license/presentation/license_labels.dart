import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/license/license_period.dart';
import 'package:licoreria_system/core/license/license_status.dart';
import 'package:licoreria_system/core/utils/day_label.dart';
import 'package:licoreria_system/features/license/constants/license_strings.dart';
import 'package:licoreria_system/features/license/domain/entities/loaded_license.dart';

/// What "Licencia" says of a status — BR-128.
extension LicenseStatusLabel on LicenseStatus {
  String get label => switch (this) {
    LicenseNotRequired() => LicenseStrings.notRequired,
    LicenseUnreadable() => LicenseStrings.notRead,
    LicenseNone() => LicenseStrings.none,
    LicenseClockBehind(:final now) => AppStrings.replace(
      LicenseStrings.clockBehind,
      {'hoy': DayLabel.numeric(now)},
    ),
    LicenseActive(:final until) => AppStrings.replace(LicenseStrings.active, {
      'fecha': DayLabel.numeric(until),
    }),
    LicenseExpiring(:final until) => AppStrings.replace(
      LicenseStrings.expiring,
      {'fecha': DayLabel.numeric(until)},
    ),
    LicenseGrace(:final until) => AppStrings.replace(LicenseStrings.grace, {
      'fecha': DayLabel.numeric(until),
      'gracia': DayLabel.numeric(LicensePeriod.lastGraceDay(until)),
    }),
    LicenseExpired(:final until, :final now) => AppStrings.replace(
      LicenseStrings.expired,
      {'fecha': DayLabel.numeric(until), 'hoy': DayLabel.numeric(now)},
    ),
  };
}

/// What it says of a license just loaded.
extension LoadedLicenseLabel on LoadedLicense {
  String get label => AppStrings.replace(
    hasEnded ? LicenseStrings.loadedExpired : LicenseStrings.loaded,
    {'fecha': DayLabel.numeric(until)},
  );
}
