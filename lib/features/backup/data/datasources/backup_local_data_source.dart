import 'dart:io';

import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/database/store_cutoff.dart';
import 'package:licoreria_system/core/datasources/base_local_data_source.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/clock.dart';
import 'package:licoreria_system/features/backup/constants/backup_strings.dart';

/// What the backup reads from the database, and the copy itself — BR-123.
@lazySingleton
class BackupLocalDataSource extends BaseLocalDataSource {
  const BackupLocalDataSource(super.database, this._clock);

  final Clock _clock;

  /// When the latest cash session was closed, again on every write to the
  /// sessions.
  Stream<DateTime?> watchLastClose() => database
      .watchTables({database.cashSessionsTable})
      .asyncMap((_) => lastCloseAt());

  /// To the second: that is as precise as a file's date, which it is compared
  /// with. A close dated after now was made with the PC's clock ahead: it would
  /// hide every real one until that day (BR-123).
  Future<DateTime?> lastCloseAt() => guard(() async {
    final sessions = database.cashSessionsTable;
    final latest = sessions.closedAt.max();
    final row =
        await (database.selectOnly(sessions)
              ..addColumns([latest])
              ..where(
                sessions.deletedAt.isNull() &
                    sessions.closedAt.isSmallerOrEqualValue(
                      _clock.now().millisecondsSinceEpoch,
                    ),
              ))
            .getSingle();
    final closedAt = row.read(latest);
    if (closedAt == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(
      closedAt - closedAt % Duration.millisecondsPerSecond,
    );
  }, context: 'lastCloseAt');

  Future<int> cutoffMinutes() =>
      guard(database.readCutoffMinutes, context: 'cutoffMinutes');

  /// Whether anyone has been created: before that there is nothing to lose.
  Future<bool> hasData() => guard(
    () async => await database.usersTable.count().getSingle() > 0,
    context: 'hasData',
  );

  /// Writes the whole database, as it is now, to [destination], which must not
  /// exist.
  ///
  /// `VACUUM INTO` and not a copy of the file: the app has the database open,
  /// and a file copied in the middle of a sale could hold half of it (ADR-0041).
  Future<void> copyInto(File destination) async {
    try {
      await guard(
        () => database.customStatement('VACUUM INTO ?', [destination.path]),
        context: 'copyInto',
      );
    } on PersistenceError catch (error) {
      // "La base está dañada" or "no queda espacio" tell her more than that the
      // copy failed. Anything else is about the copy, not about her data.
      if (error.message != AppStrings.persistenceUnexpected) rethrow;
      throw error.copyWith(message: BackupStrings.copyFailed);
    }
  }
}
