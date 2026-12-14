import 'dart:io';

import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/database/database_location.dart';
import 'package:licoreria_system/core/database/seeds/demo_seed.dart';
import 'package:licoreria_system/features/backup/data/datasources/backup_files_data_source.dart';
import 'package:licoreria_system/features/backup/data/datasources/simulated_usb_drive_data_source.dart';
import 'package:licoreria_system/features/backup/data/datasources/usb_drive_data_source.dart';
import 'package:licoreria_system/features/backup/data/datasources/windows_usb_drive_data_source.dart';

/// `--dart-define=SEED=demo`, as `database_opener.dart` reads it.
const bool _demo = String.fromEnvironment('SEED') == DemoSeed.flagValue;

/// Where the copies go, and which USB sticks are seen: the real ones on
/// Windows, a simulated one anywhere else and in the demo build (ADR-0041).
@module
abstract class BackupModule {
  @preResolve
  @lazySingleton
  Future<BackupFilesDataSource> files() async =>
      BackupFilesDataSource(await DatabaseLocation.resolveBackupsDirectory());

  @preResolve
  @lazySingleton
  Future<UsbDriveDataSource> usbDrives() async {
    if (Platform.isWindows && !_demo) return const WindowsUsbDriveDataSource();
    final root = await DatabaseLocation.resolveDirectory();
    return SimulatedUsbDriveDataSource(
      Directory(
        '${root.path}${Platform.pathSeparator}'
        '${SimulatedUsbDriveDataSource.folderName}',
      ),
    );
  }
}
