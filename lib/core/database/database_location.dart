import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Where the database lives — ADR-0031.
///
/// `Documents\LicoreriaSystem\licoreria.sqlite`, with `backups\` beside it and,
/// once she exports a report, `reports\` too. **The folder is visible on purpose.**
/// `AppData\Roaming` is the correct choice by Windows convention and it was rejected for a practical reason that outweighs it: the
/// shopkeeper will never find that folder to copy the database onto a USB stick, and
/// the manual backup is the project's last safety net.
///
/// The cost is accepted openly — data in plain sight can be deleted by accident, and
/// the automatic backups are what mitigate that.
///
/// On macOS the same call resolves inside the app's container, which is what makes
/// the secondary macOS build work without a second code path (ADR-0035).
abstract final class DatabaseLocation {
  /// Named in the English the code uses, unlike the seeded content the shopkeeper
  /// reads. She sees this one too, in Explorer, but it is a path rather than
  /// content and it matches the product's name.
  static const String folderName = 'LicoreriaSystem';

  static const String fileName = 'licoreria.sqlite';

  static const String backupsFolderName = 'backups';

  /// The CSV files of the reports. The export creates it, not the app's start.
  static const String reportsFolderName = 'reports';

  /// Creates the folder tree if it is not there and returns the database file.
  ///
  /// The file itself is **not** created here: whether it exists is the signal
  /// [DatabaseBackup] reads to decide whether a migration is about to run.
  static Future<File> resolveFile() async {
    final root = await resolveDirectory();
    return File('${root.path}${Platform.pathSeparator}$fileName');
  }

  /// The visible folder, created if missing.
  static Future<Directory> resolveDirectory() async {
    final documents = await getApplicationDocumentsDirectory();
    final directory = Directory(
      '${documents.path}${Platform.pathSeparator}$folderName',
    );
    if (!directory.existsSync()) {
      directory.createSync(recursive: true);
    }
    return directory;
  }

  /// `backups\` next to the database, created if missing.
  static Future<Directory> resolveBackupsDirectory() async {
    final root = await resolveDirectory();
    final directory = Directory(
      '${root.path}${Platform.pathSeparator}$backupsFolderName',
    );
    if (!directory.existsSync()) {
      directory.createSync(recursive: true);
    }
    return directory;
  }
}
