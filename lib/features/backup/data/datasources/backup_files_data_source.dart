import 'dart:io';
import 'dart:isolate';

import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/database/database_location.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/backup/constants/backup_strings.dart';
import 'package:licoreria_system/features/backup/domain/entities/usb_drive.dart';
import 'package:sqlite3/sqlite3.dart';

/// A copy put on a stick: when it was made, which is what the stick holds, and
/// which old copies there could not be deleted and why, for the log.
typedef UsbCopy = ({DateTime takenAt, String? problem});

/// The folder of copies: `licoreria-2026-12-12.sqlite`, one per business day,
/// the last [retainedDays] — BR-123. The same on a USB stick (BR-124).
///
/// A copy is written under another name, checked, and only then takes the place
/// of the day's previous one: what has the right name is always whole.
///
/// The copies taken before a migration (`pre-v…`) live in the same folder and
/// are not touched (ADR-0025).
class BackupFilesDataSource {
  const BackupFilesDataSource(this.directory);

  final Directory directory;

  /// Two weeks: long enough to notice that something went wrong, and about 2 GB
  /// after a year of sales.
  static const int retainedDays = 14;

  static const String _temporaryName = 'copying.tmp';
  static final RegExp _name = RegExp(r'^licoreria-\d{4}-\d{2}-\d{2}\.sqlite$');

  /// The folder of copies a USB stick has once one was made there.
  static Directory directoryOn(String driveRoot) => Directory(
    _join(
      _join(driveRoot, DatabaseLocation.folderName),
      DatabaseLocation.backupsFolderName,
    ),
  );

  /// When each copy up to [today] was made, oldest first. Empty when the folder
  /// is not there.
  List<DateTime> copyTimes({required DateTime today}) => _mapping(
    BackupStrings.loadFailed,
    () => [
      for (final file in _copiesUntil(today, directory))
        file.lastModifiedSync(),
    ]..sort(),
  );

  /// Puts what [write] writes in the place of the copy of [businessDay].
  ///
  /// Answers which old copies could not be deleted and why, for the log; `null`
  /// when there were none. The new one is in its place either way.
  Future<String?> store({
    required DateTime businessDay,
    required DateTime takenAt,
    required Future<void> Function(File destination) write,
  }) => _replace(
    directory,
    name: _nameOf(businessDay),
    today: businessDay,
    takenAt: takenAt,
    write: write,
    failedMessage: BackupStrings.copyFailed,
    fullMessage: AppStrings.persistenceDiskFull,
  );

  /// Puts the newest copy up to [today] on [drive], creating its folder the
  /// first time. Answers when that copy was made, which is days ago if no new
  /// one could be made since, and what [store] answers.
  ///
  /// Off the main isolate, all of it: creating the folder on a real stick took
  /// ten seconds, with the app frozen meanwhile (2026-12-13).
  Future<UsbCopy> copyNewestTo(UsbDrive drive, {required DateTime today}) {
    final source = directory;
    return Isolate.run(() => _copyNewest(source, drive.root, today));
  }

  static Future<UsbCopy> _copyNewest(
    Directory directory,
    String root,
    DateTime today,
  ) async {
    final newest = _mapping(
      BackupStrings.loadFailed,
      () => _copiesUntil(today, directory).firstOrNull,
    );
    if (newest == null) {
      throw const AppError.persistence(
        message: BackupStrings.copyFailed,
        code: 'no-copy',
        context: 'copyNewestTo',
      );
    }
    final takenAt = newest.lastModifiedSync();
    final problem = await _replace(
      directoryOn(root),
      name: _nameIn(newest),
      today: today,
      takenAt: takenAt,
      write: (destination) => _copyInto(destination, newest),
      failedMessage: BackupStrings.usbCopyFailed,
      fullMessage: BackupStrings.usbFull,
    );
    return (takenAt: takenAt, problem: problem);
  }

  /// Not `File.copy`: on Windows it writes under a name of its own first, and a
  /// stick pulled out then would keep that file for good.
  static Future<void> _copyInto(File destination, File source) async {
    final output = await destination.open(mode: FileMode.writeOnly);
    try {
      await for (final chunk in source.openRead()) {
        await output.writeFrom(chunk);
      }
      // On the stick, not in a cache: next she is told that she can pull it out.
      await output.flush();
    } finally {
      await output.close();
    }
  }

  static Future<String?> _replace(
    Directory directory, {
    required String name,
    required DateTime today,
    required DateTime takenAt,
    required Future<void> Function(File destination) write,
    required String failedMessage,
    required String fullMessage,
  }) async {
    final temporary = File(_join(directory.path, _temporaryName));
    try {
      directory.createSync(recursive: true);
      // Left by a copy the PC was turned off in the middle of.
      if (temporary.existsSync()) temporary.deleteSync();
      await write(temporary);
      await _check(temporary.path);
      temporary
        ..setLastModifiedSync(takenAt)
        ..renameSync(_join(directory.path, name));
      return _prune(directory, today);
    } on FileSystemException catch (exception) {
      throw _discarding(
        temporary,
        _mapped(exception, failedMessage, fullMessage: fullMessage),
      );
    } on AppError catch (error) {
      throw _discarding(temporary, error);
    }
  }

  /// Opens the copy and has SQLite walk it whole, off the main isolate: a year
  /// of sales takes a while, and more on a USB stick.
  static Future<void> _check(String path) async {
    final problem = await Isolate.run(() {
      try {
        final copy = sqlite3.open(path, mode: OpenMode.readOnly);
        try {
          final result = copy.select('PRAGMA quick_check').first.values.first;
          return result == 'ok' ? null : '$result';
        } finally {
          copy.close();
        }
      } on SqliteException catch (exception) {
        return '$exception';
      }
    });
    if (problem != null) {
      throw AppError.persistence(
        message: BackupStrings.copyDamaged,
        code: 'quick-check',
        context: problem,
      );
    }
  }

  /// Deletes the copies past the last [retainedDays], and answers why some
  /// could not be: one that another program has open does not make the new copy
  /// a failure, and the next one tries again.
  static String? _prune(Directory directory, DateTime today) {
    final problems = <String>[];
    for (final old in _copiesUntil(today, directory).skip(retainedDays)) {
      try {
        old.deleteSync();
      } on FileSystemException catch (exception) {
        problems.add('$exception');
      }
    }
    return problems.isEmpty ? null : problems.join('; ');
  }

  /// Deletes half a copy, which may be what filled the disk, and answers why
  /// the copy failed. If it cannot be deleted either, [error] takes that to the
  /// log with it: what she is told does not change, and the next copy tries
  /// again.
  static AppError _discarding(File temporary, AppError error) {
    try {
      if (temporary.existsSync()) temporary.deleteSync();
      return error;
    } on FileSystemException catch (exception) {
      return error.copyWith(context: '${error.context}; $exception');
    }
  }

  /// The copies up to [today], newest first. By name, which is the day: a file's
  /// date changes when someone opens it.
  ///
  /// **The ones dated later are set apart** (BR-123): the clock was wrong when
  /// they were made, or is wrong now, and nothing here can tell which.
  static List<File> _copiesUntil(DateTime today, Directory directory) {
    if (!directory.existsSync()) return [];
    return [
      for (final entry in directory.listSync())
        if (entry is File &&
            _name.hasMatch(_nameIn(entry)) &&
            _nameIn(entry).compareTo(_nameOf(today)) <= 0)
          entry,
    ]..sort((a, b) => _nameIn(b).compareTo(_nameIn(a)));
  }

  static T _mapping<T>(String message, T Function() operation) {
    try {
      return operation();
    } on FileSystemException catch (exception) {
      throw _mapped(exception, message);
    }
  }

  static AppError _mapped(
    FileSystemException exception,
    String message, {
    String? fullMessage,
  }) {
    final code = exception.osError?.errorCode;
    return AppError.persistence(
      message: _diskFullCodes.contains(code) ? fullMessage ?? message : message,
      code: '$code',
      context: '$exception',
    );
  }

  /// `ERROR_HANDLE_DISK_FULL` and `ERROR_DISK_FULL` on Windows, `ENOSPC` on
  /// macOS.
  static const Set<int> _diskFullCodes = {39, 112, 28};

  static String _nameOf(DateTime day) {
    final date = day.toIso8601String().split('T').first;
    return 'licoreria-$date.sqlite';
  }

  static String _nameIn(File file) =>
      file.path.split(Platform.pathSeparator).last;

  /// A drive's root already ends with the separator.
  static String _join(String parent, String child) =>
      parent.endsWith(Platform.pathSeparator)
      ? '$parent$child'
      : '$parent${Platform.pathSeparator}$child';
}
