import 'dart:async';

import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/license/license.dart';
import 'package:licoreria_system/core/license/license_build.dart';
import 'package:licoreria_system/core/license/license_days.dart';
import 'package:licoreria_system/core/license/license_status.dart';
import 'package:licoreria_system/core/license/license_verifier.dart';
import 'package:licoreria_system/core/logging/app_logger.dart';
import 'package:licoreria_system/core/repositories/base_repository.dart';
import 'package:licoreria_system/core/utils/business_day.dart';
import 'package:licoreria_system/core/utils/clock.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/license/constants/license_strings.dart';
import 'package:licoreria_system/features/license/data/datasources/license_file_data_source.dart';
import 'package:licoreria_system/features/license/data/datasources/license_local_data_source.dart';
import 'package:licoreria_system/features/license/domain/entities/loaded_license.dart';
import 'package:licoreria_system/features/license/domain/entities/stored_license.dart';
import 'package:licoreria_system/features/license/domain/repositories/license_repository.dart';
import 'package:licoreria_system/features/license/domain/repositories/pc_code_reader.dart';

/// A license kept on this PC that is good, with the days it was used on.
typedef _Kept = ({String text, License license, LicenseDays days});

/// One instance for the app: it is what keeps a check and a load from running
/// at once, and what remembers the last status known.
@LazySingleton(as: LicenseRepository)
class LicenseRepositoryImpl extends BaseRepository
    implements LicenseRepository {
  LicenseRepositoryImpl(
    this._file,
    this._pcCode,
    this._database,
    this._build,
    this._clock,
    this._logger,
  );

  final LicenseFileDataSource _file;
  final PcCodeReader _pcCode;
  final LicenseLocalDataSource _database;
  final LicenseBuild _build;
  final Clock _clock;
  final AppLogger _logger;

  final StreamController<LicenseStatus> _statuses =
      StreamController.broadcast();

  /// The last one worked out since the app opened: a failed read keeps it.
  LicenseStatus? _known;

  /// What could not be written, for the next check: a full disk does not make
  /// it forget which days went by.
  StoredLicense? _unsaved;

  /// A check runs every minute, so a failure is logged when it starts and not
  /// again until it is over: it would fill the log.
  bool _isReadFailing = false;
  bool _isWriteFailing = false;

  /// The check or the load that is running, or the last one.
  Future<void> _running = Future.value();

  @override
  Stream<LicenseStatus> watchStatus() =>
      Stream<LicenseStatus>.multi((listener) {
        final statuses = _statuses.stream.listen(listener.add);
        listener.onCancel = statuses.cancel;
        unawaited(check());
      }).distinct();

  @override
  Future<LicenseStatus> check() => _oneAtATime(() async {
    if (!_build.needsLicense) {
      return _say(const LicenseStatus.notRequired());
    }
    final result = await guard(_workOut);
    final error = result.errorOrNull;
    if (error != null && !_isReadFailing) {
      _logger.e('The license could not be checked', error: error);
    }
    _isReadFailing = error != null;
    return _say(
      _known = result.dataOrNull ?? _known ?? const LicenseStatus.unreadable(),
    );
  });

  @override
  Future<Result<String, AppError>> readPcCode() => guard(_pcCode.read);

  @override
  Future<Result<LoadedLicense, AppError>> keep(String text, License license) =>
      _oneAtATime(
        () => guard(() async {
          final today = await _today();
          final before = await _keptForLoad();
          if (before != null &&
              license.issuedAt.isBefore(before.license.issuedAt)) {
            throw const AppError.business(
              message: LicenseStrings.olderThanKept,
              code: 'BR-128',
              context: 'LicenseRepository.keep',
            );
          }
          final starts =
              before == null ||
              license.issuedAt.isAfter(before.license.issuedAt);
          final days = starts
              ? LicenseDays.startingAt(license.issuedAt)
              : before.days;
          final noted = days.notedOn(today) ?? days;
          await _file.write(StoredLicense(text: text, days: noted));
          _unsaved = null;
          _isWriteFailing = false;
          // From the one just kept, never the status known before it.
          _say(
            _known = _build.needsLicense
                ? _statusOf(license, noted, today)
                : const LicenseStatus.notRequired(),
          );
          return LoadedLicense(
            until: license.until,
            hasEnded: today.isAfter(license.until),
          );
        }),
      );

  Future<LicenseStatus> _workOut() async {
    final stored = await _file.read();
    final pcCode = await _pcCode.read();
    final today = await _today();
    final kept = await _verified(stored, pcCode);
    if (stored == null || kept == null) return const LicenseStatus.none();

    // `null` with the clock behind: there is nothing to note.
    final days = kept.days.notedOn(today);
    if (days != null && days != stored.days) {
      await _note(StoredLicense(text: stored.text, days: days));
    }
    return _statusOf(kept.license, days ?? kept.days, today);
  }

  /// A failure is only logged: the status is the same, and it never stops a
  /// sale (BR-128).
  Future<void> _note(StoredLicense license) async {
    final error = (await guard(() => _file.write(license))).errorOrNull;
    if (error != null && !_isWriteFailing) {
      _logger.e('The days of the license could not be saved', error: error);
    }
    _isWriteFailing = error != null;
    _unsaved = error == null ? null : license;
  }

  LicenseStatus _statusOf(License license, LicenseDays days, DateTime today) =>
      LicenseStatus.of(license, days: days, today: today, now: _clock.now());

  /// `null` when [stored] is not a good license of this PC.
  Future<_Kept?> _verified(StoredLicense? stored, String pcCode) async {
    if (stored == null) return null;
    final verifier = LicenseVerifier(
      publicKeys: _build.publicKeys,
      pcCode: pcCode,
    );
    final reading = await verifier.verify(stored.text);
    if (reading is! LicenseValid) return null;
    final unsaved = _unsaved;
    return (
      text: stored.text,
      license: reading.license,
      days:
          (unsaved?.text == stored.text ? unsaved?.days : null) ??
          stored.days ??
          LicenseDays.startingAt(reading.license.issuedAt),
    );
  }

  /// The one a new license would replace. If it cannot be read there is nothing
  /// to compare with, and the new one takes its place.
  Future<_Kept?> _keptForLoad() async {
    final result = await guard(
      () async => _verified(await _file.read(), await _pcCode.read()),
    );
    if (result case Error(:final error)) {
      _logger.e('The license being replaced could not be read', error: error);
    }
    return result.dataOrNull;
  }

  /// The business day it is now (ADR-0030).
  Future<DateTime> _today() async => BusinessDay.of(
    _clock.now().millisecondsSinceEpoch,
    cutoffMinutes: await _database.cutoffMinutes(),
  );

  LicenseStatus _say(LicenseStatus status) {
    _statuses.add(status);
    return status;
  }

  /// Runs [operation] after the one before it.
  Future<T> _oneAtATime<T>(Future<T> Function() operation) {
    final result = _running.then((_) => operation());
    // Whoever asked hears of a failure; the next one does not.
    _running = result.then((_) {}, onError: (Object _) {});
    return result;
  }
}
