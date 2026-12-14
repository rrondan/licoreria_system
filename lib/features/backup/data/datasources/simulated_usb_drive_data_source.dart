import 'dart:io';

import 'package:licoreria_system/features/backup/data/datasources/backup_files_data_source.dart';
import 'package:licoreria_system/features/backup/data/datasources/usb_drive_data_source.dart';
import 'package:licoreria_system/features/backup/domain/entities/usb_drive.dart';

/// A folder that plays the stick, off Windows and in the demo build: it is
/// "connected" while it exists.
///
/// **The demo build never sees the real ones.** A stick is recognised by its
/// folder, so made-up sales would take the place of the store's copies
/// (ADR-0041).
class SimulatedUsbDriveDataSource implements UsbDriveDataSource {
  const SimulatedUsbDriveDataSource(this.directory);

  static const String folderName = 'usb-simulado';

  final Directory directory;

  @override
  Future<List<UsbDrive>> connectedDrives() async => [
    if (directory.existsSync())
      UsbDrive(
        root: directory.path,
        label: folderName,
        hasBackups: BackupFilesDataSource.directoryOn(directory.path)
            .existsSync(),
      ),
  ];
}
