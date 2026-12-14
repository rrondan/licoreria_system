import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/core/utils/business_day.dart';

part 'backup_schedule.freezed.dart';

/// What decides whether the database has to be copied now — BR-123.
@freezed
sealed class BackupSchedule with _$BackupSchedule {
  const factory BackupSchedule({
    /// Whether there is anything to lose: someone to sign in as. An empty
    /// database is never copied, so a reinstalled PC does not write one over
    /// the day's good copy before the old data is put back.
    required bool hasData,

    /// When the newest copy on this PC was made.
    required DateTime? lastCopyAt,

    /// When the latest cash session was closed.
    required DateTime? lastCloseAt,

    /// `store.cutoff_hour`, in minutes (ADR-0030).
    required int cutoffMinutes,
  }) = _BackupSchedule;

  const BackupSchedule._();

  /// Due when nothing was copied yet, when a cash session closed since, and
  /// when the newest copy is of an earlier business day. A copy from the future
  /// was made with the PC's clock wrong, and says nothing.
  bool isDueAt(DateTime now) {
    if (!hasData) return false;
    final copiedAt = lastCopyAt;
    if (copiedAt == null || copiedAt.isAfter(now)) return true;
    final closedAt = lastCloseAt;
    if (closedAt != null && copiedAt.isBefore(closedAt)) return true;
    return BusinessDay.isEarlierDay(
      copiedAt.millisecondsSinceEpoch,
      now.millisecondsSinceEpoch,
      cutoffMinutes: cutoffMinutes,
    );
  }
}
