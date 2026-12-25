import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/core/license/license_days.dart';

part 'stored_license.freezed.dart';

/// What this PC keeps of its license: the text, which nobody has checked yet,
/// and the days it was used on — BR-128.
@freezed
sealed class StoredLicense with _$StoredLicense {
  const factory StoredLicense({
    required String text,

    /// `null` when they cannot be read: they start again.
    required LicenseDays? days,
  }) = _StoredLicense;
}
