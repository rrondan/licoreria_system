import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/database_backup.dart';
import 'package:licoreria_system/core/database/database_opener.dart';
import 'package:licoreria_system/core/database/newer_database_exception.dart';
import 'package:licoreria_system/core/database/store_cutoff.dart';

import '../../support/documents_folder.dart';
import '../../support/fake_clock.dart';

/// What happens on the way in, before drift sees the file.
void main() {
  late Directory documents;
  late File file;

  setUp(() {
    documents = useTemporaryDocuments();
    file = File('${documents.path}/LicoreriaSystem/licoreria.sqlite');
  });

  Future<void> writeDatabase({required int version}) async {
    file.parent.createSync(recursive: true);
    final database = AppDatabase(NativeDatabase(file));
    await database.customStatement('PRAGMA user_version = $version');
    await database.close();
  }

  test('ADR-0025: should refuse a database that a newer version already '
      'changed, and leave it as it was', () async {
    // Arrange
    const newer = AppDatabase.latestSchemaVersion + 1;
    await writeDatabase(version: newer);
    final before = file.readAsBytesSync();

    // Act
    Future<void> open() async {
      final database = await openAppDatabase(seedDemoData: false);
      await database.hasStore();
      await database.close();
    }

    // Assert
    await expectLater(
      open(),
      throwsA(
        isA<NewerDatabaseException>()
            .having((e) => e.fileVersion, 'fileVersion', newer)
            .having(
              (e) => e.appVersion,
              'appVersion',
              AppDatabase.latestSchemaVersion,
            ),
      ),
    );
    // Drift would write the lower version, and the next update would repeat a
    // step on tables that already have it.
    expect(DatabaseBackup.readSchemaVersion(file), newer);
    expect(file.readAsBytesSync(), before);
  });

  test('should open a database of its own version', () async {
    // Arrange
    await writeDatabase(version: AppDatabase.latestSchemaVersion);

    // Act
    final database = await openAppDatabase(seedDemoData: false);
    addTearDown(database.close);

    // Assert
    expect(await database.hasStore(), isFalse);
  });

  test('should load the demo data and then the history for '
      'SEED=history', () async {
    final database = await openAppDatabase(
      seedDemoData: true,
      seedHistory: true,
      clock: FakeClock(DateTime(2026, 12, 21, 12)),
    );
    addTearDown(database.close);

    expect(await database.select(database.salesTable).get(), hasLength(200));
  });
}
