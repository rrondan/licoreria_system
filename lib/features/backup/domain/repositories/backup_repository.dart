import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/backup/domain/entities/backup_schedule.dart';
import 'package:licoreria_system/features/backup/domain/entities/backup_status.dart';
import 'package:licoreria_system/features/backup/domain/entities/usb_drive.dart';

/// The copies of the database, on this PC and on USB sticks — ADR-0041.
abstract interface class BackupRepository {
  /// Emits again after every copy, made or failed, and after [refresh].
  Stream<BackupStatus> watchStatus();

  /// Reads the status again: a week without a USB copy passes on its own,
  /// with nothing written (BR-125).
  void refresh();

  /// When the latest cash session was closed, again each time one closes.
  Stream<DateTime?> watchLastClose();

  Future<Result<BackupSchedule, AppError>> readSchedule();

  /// Copies the database to the `backups` folder, checks the copy, and puts it
  /// in the place of the one of the same business day (BR-123). One at a time:
  /// a second call waits.
  Future<Result<void, AppError>> makeCopy();

  Future<Result<List<UsbDrive>, AppError>> connectedUsbDrives();

  /// Puts the newest copy of this PC on [drive] (BR-124).
  Future<Result<void, AppError>> copyToUsb(UsbDrive drive);

  /// Why the last copy to a stick failed, `null` when it did not: what tells
  /// that it has to be tried again (BR-124).
  Future<Result<String?, AppError>> usbFailure();

  /// Shows the `backups` folder in Explorer.
  Future<Result<void, AppError>> openFolder();
}
