import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/backup/data/datasources/windows_usb_drive_data_source.dart';

/// The real call, on whatever PC runs the tests. What a stick looks like can
/// only be seen with one connected.
void main() {
  test(
    'should list the drives without offering the one Windows is on',
    () async {
      final drives = await const WindowsUsbDriveDataSource().connectedDrives();

      final system = Platform.environment['SystemDrive'];
      expect(drives.map((drive) => drive.root), isNot(contains('$system\\')));
    },
    skip: !Platform.isWindows,
  );
}
