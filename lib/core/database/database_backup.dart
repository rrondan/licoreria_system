import 'dart:io';
import 'dart:typed_data';

/// The automatic copy taken **before** a migration runs — ADR-0025.
///
/// ## Why this is not in `beforeOpen`
///
/// ADR-0025 says "`beforeOpen` copies the `.sqlite` file to
/// `backups/pre-v{N}-{timestamp}.sqlite` before applying any `onUpgrade`". That is
/// the right intention expressed through a mechanism that cannot deliver it: drift
/// runs `beforeOpen` **after** `onCreate`/`onUpgrade`, so by the time the callback
/// fires the migration has already happened and there is nothing left to protect.
///
/// The backup therefore has to be taken before the database is opened at all, which
/// is what this class does. It is called by [openAppDatabase] on the way in, and the
/// intention of ADR-0025 is preserved exactly: **no `onUpgrade` ever runs against a
/// file that has not been copied first.**
///
/// ## Why the version is read from the file header
///
/// Deciding whether a migration is pending means knowing the file's `user_version`,
/// and asking SQLite would mean opening the database — the thing we are trying not to
/// do yet. SQLite's file format puts the user version at **byte offset 60 of the
/// 100-byte header, as a big-endian 32-bit integer**, and that is a documented,
/// stable part of the format rather than an implementation detail. Reading 64 bytes
/// is cheaper than an open and cannot itself trigger a migration.
class DatabaseBackup {
  const DatabaseBackup({
    required this.databaseFile,
    required this.backupsDirectory,
    this.retainedCopies = 10,
  });

  final File databaseFile;
  final Directory backupsDirectory;

  /// ADR-0025 fixes ten. Enough to walk back several bad releases, few enough not
  /// to fill an entry-level PC's disk — which would itself produce the
  /// `AppError.persistence` this is meant to prevent.
  final int retainedCopies;

  /// Byte offset of `user_version` in the SQLite file header.
  static const int _userVersionOffset = 60;

  /// A file shorter than the header is not a database — an empty file, or a
  /// half-finished copy.
  static const int _headerLength = 100;

  /// What every SQLite file starts with.
  static const String _magic = 'SQLite format 3\u0000';

  /// Copies the database if [targetSchemaVersion] is ahead of the file's, then
  /// prunes old copies. Returns the file written, or `null` when nothing was due.
  ///
  /// Returning `null` covers three cases that all mean "no migration is pending":
  /// the file does not exist yet, it is already at the target version, or it is
  /// ahead of it — a downgrade, which `openAppDatabase` refuses before this.
  Future<File?> backupIfMigrationPending({
    required int targetSchemaVersion,
  }) async {
    if (!databaseFile.existsSync()) return null;

    final currentVersion = readSchemaVersion(databaseFile);
    if (currentVersion == null || currentVersion >= targetSchemaVersion) {
      return null;
    }

    if (!backupsDirectory.existsSync()) {
      backupsDirectory.createSync(recursive: true);
    }

    // The name says what it is without opening it: the version it is a copy *of*,
    // and when. `pre-v2-...` is the file you want when v2 went wrong.
    final timestamp = DateTime.now()
        .toUtc()
        .toIso8601String()
        .replaceAll(':', '-')
        .replaceAll('.', '-');
    final destination = File(
      '${backupsDirectory.path}${Platform.pathSeparator}'
      'pre-v$targetSchemaVersion-$timestamp.sqlite',
    );

    databaseFile.copySync(destination.path);
    _pruneOldCopies();
    return destination;
  }

  /// The `user_version` stored in the file, or `null` if this is not a database.
  ///
  /// Static and public because it is the one piece here worth testing on its own:
  /// a wrong offset would silently report version 0 for every file, which reads as
  /// "migration pending" and would produce a backup on every single launch.
  static int? readSchemaVersion(File file) {
    if (!file.existsSync()) return null;

    final handle = file.openSync();
    try {
      if (handle.lengthSync() < _headerLength) return null;
      if (String.fromCharCodes(handle.readSync(_magic.length)) != _magic) {
        return null;
      }
      handle.setPositionSync(_userVersionOffset);
      final bytes = handle.readSync(4);
      if (bytes.length < 4) return null;
      return ByteData.view(
        bytes.buffer,
        bytes.offsetInBytes,
      ).getUint32(0, Endian.big);
    } finally {
      handle.closeSync();
    }
  }

  /// Keeps the newest [retainedCopies] and deletes the rest.
  void _pruneOldCopies() {
    final copies =
        backupsDirectory
            .listSync()
            .whereType<File>()
            .where((file) => file.path.contains('pre-v'))
            .toList()
          ..sort(
            (a, b) => b.statSync().modified.compareTo(a.statSync().modified),
          );

    for (final file in copies.skip(retainedCopies)) {
      file.deleteSync();
    }
  }
}
