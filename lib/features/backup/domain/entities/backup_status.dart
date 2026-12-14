import 'package:freezed_annotation/freezed_annotation.dart';

part 'backup_status.freezed.dart';

/// How the copies are, for the Respaldo screen and the dark bar — BR-125.
@freezed
sealed class BackupStatus with _$BackupStatus {
  const factory BackupStatus({
    required DateTime? lastCopyAt,
    required DateTime? lastUsbCopyAt,

    /// A week has gone by with no copy on a USB stick: the dark bar says so.
    required bool isUsbDue,

    /// Why the last copy on this PC failed; `null` when it did not.
    required String? failure,

    /// Why the last copy to a USB stick failed; `null` when it did not.
    required String? usbFailure,
  }) = _BackupStatus;

  const BackupStatus._();

  static const Duration _usbInterval = Duration(days: 7);

  /// BR-125. With no USB copy yet the week counts from the oldest copy on this
  /// PC, so a new install is not asked for one on its first day. A USB copy from
  /// the future was made with the PC's clock wrong, and says nothing: one is
  /// asked for, instead of keeping quiet until that day.
  static bool usbDueAt(
    DateTime now, {
    required DateTime? lastUsbCopyAt,
    required DateTime? oldestCopyAt,
  }) {
    if (lastUsbCopyAt != null && lastUsbCopyAt.isAfter(now)) return true;
    final since = lastUsbCopyAt ?? oldestCopyAt;
    return since != null && now.difference(since) >= _usbInterval;
  }
}
