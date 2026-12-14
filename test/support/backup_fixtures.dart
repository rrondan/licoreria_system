import 'package:licoreria_system/features/backup/domain/entities/backup_schedule.dart';
import 'package:licoreria_system/features/backup/domain/entities/backup_status.dart';
import 'package:licoreria_system/features/backup/domain/entities/usb_drive.dart';

import 'fake_clock.dart';

/// A store with data, the default cutoff, and no copy or close unless told.
BackupSchedule buildSchedule({
  bool hasData = true,
  DateTime? lastCopyAt,
  DateTime? lastCloseAt,
}) => BackupSchedule(
  hasData: hasData,
  lastCopyAt: lastCopyAt,
  lastCloseAt: lastCloseAt,
  cutoffMinutes: 300,
);

/// Copied at [tenAm] and nothing wrong, unless told otherwise.
BackupStatus buildBackupStatus({
  DateTime? lastCopyAt,
  DateTime? lastUsbCopyAt,
  bool isUsbDue = false,
  String? failure,
  String? usbFailure,
}) => BackupStatus(
  lastCopyAt: lastCopyAt ?? tenAm,
  lastUsbCopyAt: lastUsbCopyAt,
  isUsbDue: isUsbDue,
  failure: failure,
  usbFailure: usbFailure,
);

const UsbDrive knownStick = UsbDrive(
  root: r'E:\',
  label: 'VENTAS',
  hasBackups: true,
);

const UsbDrive newStick = UsbDrive(
  root: r'F:\',
  label: null,
  hasBackups: false,
);
