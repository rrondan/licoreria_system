import 'dart:async';

import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/logging/app_logger.dart';
import 'package:licoreria_system/core/utils/clock.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/backup/domain/repositories/backup_repository.dart';
import 'package:meta/meta.dart';

/// Makes the copies nobody asks for — BR-123, BR-124: when a cash session
/// closes, and when the newest copy is of an earlier business day. With a stick
/// connected that already holds copies, each one goes there too; if it did not
/// arrive, it is tried again while the stick is connected.
///
/// It looks on start, on every close and every [checkEvery], so an app left
/// open for days still copies, and a copy that failed is tried again. **Nothing
/// waits for it**: not the first screen, not the close.
///
/// Started once, by `main()`, after the container is wired.
@lazySingleton
class AutomaticBackup {
  AutomaticBackup(
    this._backups,
    this._clock,
    this._logger, {
    @ignoreParam this.checkEvery = _defaultInterval,
  });

  final BackupRepository _backups;
  final Clock _clock;
  final AppLogger _logger;
  final Duration checkEvery;

  static const Duration _defaultInterval = Duration(hours: 1);

  StreamSubscription<DateTime?>? _closes;
  Timer? _timer;
  bool _checking = false;
  bool _checkAgain = false;

  Future<void> start() async {
    await stop();
    // Its first emission, on listening, is the check on start.
    _closes = _backups.watchLastClose().listen(
      (_) => unawaited(check()),
      onError: (Object error, StackTrace stackTrace) => _logger.e(
        'The closes cannot be watched for the backup',
        error: error,
        stackTrace: stackTrace,
      ),
    );
    _timer = Timer.periodic(checkEvery, (_) => unawaited(check()));
  }

  /// The app never stops it: it copies for as long as it runs.
  @visibleForTesting
  Future<void> stop() async {
    _timer?.cancel();
    _timer = null;
    await _closes?.cancel();
    _closes = null;
  }

  /// Copies if it is due. A call while one runs makes it look once more when it
  /// finishes, so a close in the middle of a copy is not missed.
  Future<void> check() async {
    if (_checking) {
      _checkAgain = true;
      return;
    }
    _checking = true;
    try {
      do {
        _checkAgain = false;
        await _copyIfDue();
      } while (_checkAgain);
    } finally {
      _checking = false;
    }
    _backups.refresh();
  }

  Future<void> _copyIfDue() async {
    switch (await _backups.readSchedule()) {
      case Success(data: final schedule):
        if (!schedule.isDueAt(_clock.now())) return _retryUsb();
      case Error(:final error):
        _logger.e('Whether a backup is due could not be read', error: error);
        return _retryUsb();
    }
    // The repository logs what fails, and the dark bar says it. The stick still
    // gets the newest copy there is, if it missed it.
    if (await _backups.makeCopy() is Error) return _retryUsb();
    await _copyToKnownSticks();
  }

  /// Sends the stick the newest copy here, if the last one did not reach it.
  /// Also while no new copy can be made: BR-124 tries every hour.
  Future<void> _retryUsb() async {
    switch (await _backups.usbFailure()) {
      case Success(data: null):
        return;
      case Success():
        await _copyToKnownSticks();
      case Error(:final error):
        _logger.w('Whether the USB copy failed is not known', error: error);
    }
  }

  Future<void> _copyToKnownSticks() async {
    switch (await _backups.connectedUsbDrives()) {
      case Success(data: final drives):
        for (final drive in drives.where((drive) => drive.hasBackups)) {
          await _backups.copyToUsb(drive);
        }
      case Error(:final error):
        _logger.w('The USB sticks could not be listed', error: error);
    }
  }
}
