import 'dart:io';

import 'package:licoreria_system/core/database/database_location.dart';

/// Where the rotating log file lives — ADR-0020 rule 2.
///
/// `Documents\LicoreriaSystem\logs\`, next to `backups\`. Delegates the root to
/// [DatabaseLocation] rather than resolving `path_provider` a second time: both
/// live under the same deliberately visible folder of ADR-0031, and there is no
/// reason for the log's root to diverge from the database's if that folder ever
/// moves.
abstract final class LogLocation {
  static const String folderName = 'logs';

  static const String fileName = 'app.log';

  /// The visible `logs\` folder, created if missing.
  static Future<Directory> resolveDirectory() async {
    final root = await DatabaseLocation.resolveDirectory();
    final directory = Directory(
      '${root.path}${Platform.pathSeparator}$folderName',
    );
    if (!directory.existsSync()) {
      directory.createSync(recursive: true);
    }
    return directory;
  }
}
