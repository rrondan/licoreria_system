import 'dart:async';

import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/logging/app_logger.dart';
import 'package:licoreria_system/core/repositories/base_repository.dart';
import 'package:licoreria_system/core/utils/business_day.dart';
import 'package:licoreria_system/core/utils/clock.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/backup/data/datasources/backup_files_data_source.dart';
import 'package:licoreria_system/features/backup/data/datasources/backup_local_data_source.dart';
import 'package:licoreria_system/features/backup/data/datasources/backup_settings_data_source.dart';
import 'package:licoreria_system/features/backup/data/datasources/folder_opener_data_source.dart';
import 'package:licoreria_system/features/backup/data/datasources/usb_drive_data_source.dart';
import 'package:licoreria_system/features/backup/domain/entities/backup_schedule.dart';
import 'package:licoreria_system/features/backup/domain/entities/backup_status.dart';
import 'package:licoreria_system/features/backup/domain/entities/usb_drive.dart';
import 'package:licoreria_system/features/backup/domain/repositories/backup_repository.dart';

/// One instance for the app: it is what keeps two copies from running at once,
/// and what remembers that the last one failed until one works.
@LazySingleton(as: BackupRepository)
class BackupRepositoryImpl extends BaseRepository implements BackupRepository {
  BackupRepositoryImpl(
    this._database,
    this._files,
    this._usbDrives,
    this._settings,
    this._folders,
    this._clock,
    this._logger,
  );

  final BackupLocalDataSource _database;
  final BackupFilesDataSource _files;
  final UsbDriveDataSource _usbDrives;
  final BackupSettingsDataSource _settings;
  final FolderOpenerDataSource _folders;
  final Clock _clock;
  final AppLogger _logger;

  final StreamController<void> _changes = StreamController.broadcast();

  String? _failure;

  /// Why it could not be known whether a copy is due: none is made meanwhile.
  String? _scheduleFailure;

  /// Kept in the settings too, for the next start. This one is for when they
  /// cannot be written.
  String? _usbFailure;

  /// The copy that is running, or the last one.
  Future<void> _running = Future.value();

  /// A failed read is compared like any other: `distinct` lets an error through
  /// and still drops the next status if it equals the one before the error, so
  /// whoever was told of the failure would not hear that it is over.
  @override
  Stream<BackupStatus> watchStatus() =>
      Stream<void>.multi((listener) {
            listener.add(null);
            final changes = _changes.stream.listen(listener.add);
            listener.onCancel = changes.cancel;
          })
          .asyncMap((_) => guard(_readStatus))
          .distinct()
          .map(
            (read) => switch (read) {
              Success(:final data) => data,
              Error(:final error) => throw error,
            },
          );

  Future<BackupStatus> _readStatus() async {
    final copies = _files.copyTimes(today: await _today());
    final lastUsbCopyAt = await _settings.lastUsbCopyAt();
    return BackupStatus(
      lastCopyAt: copies.lastOrNull,
      lastUsbCopyAt: lastUsbCopyAt,
      isUsbDue: BackupStatus.usbDueAt(
        _clock.now(),
        lastUsbCopyAt: lastUsbCopyAt,
        oldestCopyAt: copies.firstOrNull,
      ),
      failure: _failure ?? _scheduleFailure,
      usbFailure: await _readUsbFailure(),
    );
  }

  @override
  void refresh() => _changes.add(null);

  @override
  Stream<DateTime?> watchLastClose() => _database.watchLastClose().distinct();

  @override
  Future<Result<BackupSchedule, AppError>> readSchedule() async {
    final result = await guard(
      () async => BackupSchedule(
        hasData: await _database.hasData(),
        lastCopyAt: _files.copyTimes(today: await _today()).lastOrNull,
        lastCloseAt: await _database.lastCloseAt(),
        cutoffMinutes: await _database.cutoffMinutes(),
      ),
    );
    _scheduleFailure = result.errorOrNull?.message;
    return result;
  }

  @override
  Future<Result<void, AppError>> makeCopy() => _oneAtATime(() async {
    final result = await guard(() async {
      _logOldCopies(
        await _files.store(
          businessDay: await _today(),
          takenAt: _clock.now(),
          write: _database.copyInto,
        ),
      );
    });
    _failure = _reported(result, 'The backup failed');
    // BR-125: a failure stays until a copy works, and not being able to read
    // whether one is due is said like a copy that failed.
    if (result is Success) _scheduleFailure = null;
    return result;
  });

  @override
  Future<Result<List<UsbDrive>, AppError>> connectedUsbDrives() =>
      guard(_usbDrives.connectedDrives);

  @override
  Future<Result<void, AppError>> copyToUsb(UsbDrive drive) =>
      _oneAtATime(() async {
        final result = await guard(() async {
          final copy = await _files.copyNewestTo(drive, today: await _today());
          _logOldCopies(copy.problem);
          // What the stick holds, not when it got it: while no copy can be made
          // here, the retry sends one that can be days old (BR-125).
          await _settings.saveLastUsbCopy(copy.takenAt);
        });
        _usbFailure = _reported(result, 'The copy to ${drive.root} failed');
        if (_usbFailure case final message?) {
          _reported(
            await guard(() => _settings.saveUsbFailure(message)),
            'The failure of the USB copy could not be kept',
          );
        }
        return result;
      });

  @override
  Future<Result<String?, AppError>> usbFailure() => guard(_readUsbFailure);

  Future<String?> _readUsbFailure() async =>
      _usbFailure ?? await _settings.usbFailure();

  @override
  Future<Result<void, AppError>> openFolder() =>
      guard(() => _folders.open(_files.directory));

  /// The business day it is now (ADR-0030): what the copies are named after.
  Future<DateTime> _today() async => BusinessDay.of(
    _clock.now().millisecondsSinceEpoch,
    cutoffMinutes: await _database.cutoffMinutes(),
  );

  /// Runs [copy] after the one before it, and says the status changed.
  Future<Result<void, AppError>> _oneAtATime(
    Future<Result<void, AppError>> Function() copy,
  ) {
    final result = _running.then((_) => copy());
    _running = result.whenComplete(refresh);
    return result;
  }

  /// Only the log: the new copy is made, and the next one tries again.
  void _logOldCopies(String? problem) {
    if (problem == null) return;
    _logger.w('Old backups could not be deleted', error: problem);
  }

  /// Why [result] failed, for the status, after writing it to the log: an
  /// automatic copy has no one looking at it.
  String? _reported(Result<void, AppError> result, String what) {
    final error = result.errorOrNull;
    if (error != null) _logger.e(what, error: error);
    return error?.message;
  }
}
