import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/backup/data/datasources/backup_files_data_source.dart';
import 'package:licoreria_system/features/backup/data/datasources/simulated_usb_drive_data_source.dart';

void main() {
  test('should be connected while its folder exists, and known once it holds '
      'copies', () async {
    // Arrange
    final root = Directory.systemTemp.createTempSync('licoreria');
    addTearDown(() => root.deleteSync(recursive: true));
    final folder = Directory('${root.path}${Platform.pathSeparator}usb');
    final dataSource = SimulatedUsbDriveDataSource(folder);

    // Act & Assert
    expect(await dataSource.connectedDrives(), isEmpty);
    folder.createSync();
    expect((await dataSource.connectedDrives()).single.hasBackups, isFalse);
    BackupFilesDataSource.directoryOn(folder.path).createSync(recursive: true);
    expect((await dataSource.connectedDrives()).single.hasBackups, isTrue);
  });
}
