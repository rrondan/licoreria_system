import 'dart:io';

import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/backup/constants/backup_strings.dart';

/// Shows a folder in Explorer, or in Finder on the Mac.
@lazySingleton
class FolderOpenerDataSource {
  const FolderOpenerDataSource();

  Future<void> open(Directory directory) async {
    try {
      // Not waited for: Explorer answers 1 even when the window opens.
      await Process.start(Platform.isWindows ? 'explorer.exe' : 'open', [
        directory.path,
      ], mode: ProcessStartMode.detached);
    } on ProcessException catch (exception) {
      throw AppError.unknown(
        message: BackupStrings.folderNotOpened,
        code: '${exception.errorCode}',
        context: '$exception',
      );
    }
  }
}
