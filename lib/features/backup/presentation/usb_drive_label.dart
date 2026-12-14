import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/features/backup/constants/backup_strings.dart';
import 'package:licoreria_system/features/backup/domain/entities/usb_drive.dart';

/// A stick as Windows shows it: "VENTAS (E:)".
extension UsbDriveLabel on UsbDrive {
  String get displayName => AppStrings.replace(
    label == null
        ? BackupStrings.driveWithoutLabel
        : BackupStrings.driveWithLabel,
    {'label': label ?? '', 'root': root.replaceAll(r':\', ':')},
  );
}
