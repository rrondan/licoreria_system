import 'dart:ffi';
import 'dart:isolate';

import 'package:ffi/ffi.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/backup/constants/backup_strings.dart';
import 'package:licoreria_system/features/backup/data/datasources/backup_files_data_source.dart';
import 'package:licoreria_system/features/backup/data/datasources/usb_drive_data_source.dart';
import 'package:licoreria_system/features/backup/domain/entities/usb_drive.dart';
import 'package:win32/win32.dart';

/// The drives Windows calls removable, with something in them.
///
/// **A USB hard disk is usually a fixed drive to Windows, so it is not listed**
/// (decided 2026-12-13): offering every fixed drive would offer the PC's own.
///
/// In an isolate of its own, as the printer: asking a stick that is waking up
/// can take seconds.
class WindowsUsbDriveDataSource implements UsbDriveDataSource {
  const WindowsUsbDriveDataSource();

  @override
  Future<List<UsbDrive>> connectedDrives() => Isolate.run(_list);

  static List<UsbDrive> _list() => using((arena) {
    // Without this, Windows may show its own "there is no disk" box for a card
    // reader with no card.
    final previousMode = arena<Uint32>();
    SetThreadErrorMode(SEM_FAILCRITICALERRORS, previousMode);
    try {
      // One bit per letter, A first.
      final letters = GetLogicalDrives().value;
      // Windows itself is on one: none at all is a failure, not "no stick".
      if (letters == 0) {
        throw const AppError.hardware(
          message: BackupStrings.usbNotRead,
          code: 'logical-drives',
          context: 'connectedDrives',
        );
      }
      return [
        for (var index = 0; index < 26; index++)
          if (letters & (1 << index) != 0)
            ?_removable(
              '${String.fromCharCode('A'.codeUnitAt(0) + index)}:\\',
              arena,
            ),
      ];
    } finally {
      SetThreadErrorMode(THREAD_ERROR_MODE(previousMode.value), null);
    }
  });

  /// [root] as a stick, or `null` when it is another kind of drive, or a reader
  /// with nothing in it.
  static UsbDrive? _removable(String root, Arena arena) {
    final path = root.toPcwstr(allocator: arena);
    if (GetDriveType(path) != DRIVE_REMOVABLE) return null;
    const length = MAX_PATH + 1;
    final name = arena<Uint16>(length);
    final hasVolume = GetVolumeInformation(
      path,
      PWSTR(name.cast()),
      length,
      null,
      null,
      null,
      null,
      0,
    ).value;
    if (!hasVolume) return null;
    final label = name.cast<Utf16>().toDartString();
    return UsbDrive(
      root: root,
      label: label.isEmpty ? null : label,
      hasBackups: BackupFilesDataSource.directoryOn(root).existsSync(),
    );
  }
}
