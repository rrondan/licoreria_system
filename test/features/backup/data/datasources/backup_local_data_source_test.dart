import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/seeds/demo_seed.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/backup/constants/backup_strings.dart';
import 'package:licoreria_system/features/backup/data/datasources/backup_local_data_source.dart';

import '../../../../support/fake_clock.dart';

/// Over a file in a background isolate, as the app has it: that is where the
/// copy has to work, and where drift wraps SQLite's errors.
void main() {
  late Directory directory;
  late AppDatabase database;
  late BackupLocalDataSource dataSource;

  File file(String name) => File('${directory.path}/$name');

  setUp(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    directory = Directory.systemTemp.createTempSync('licoreria ñ ');
    database = AppDatabase(
      NativeDatabase.createInBackground(file('licoreria.sqlite')),
    );
    dataSource = BackupLocalDataSource(database, FakeClock());
  });

  tearDown(() async {
    await database.close();
    directory.deleteSync(recursive: true);
  });

  /// A session closed at [at], on top of the demo data.
  Future<void> closeSession(String id, int at) => database.customInsert(
    'INSERT INTO cash_sessions (id, created_at, updated_at, opened_at, '
    'opening_float, status, opened_by_user_id, closed_at, expected_amount, '
    'counted_amount, variance, closed_by_user_id) '
    "SELECT ?, 1, 1, 1, 5000, 'closed', id, ?, 5000, 5000, 0, id "
    'FROM users LIMIT 1',
    variables: [Variable(id), Variable(at)],
    updates: {database.cashSessionsTable},
  );

  /// Every row of every table, so nothing left out of a copy goes unseen.
  Future<Map<String, List<Map<String, Object?>>>> rowsOf(
    AppDatabase database,
  ) async => {
    for (final table in database.allTables)
      table.actualTableName: [
        for (final row
            in await database
                .customSelect(
                  'SELECT * FROM ${table.actualTableName} ORDER BY 1',
                )
                .get())
          row.data,
      ],
  };

  test('BR-123: a copy put in the place of the database should open as the '
      'same store', () async {
    // Arrange
    await DemoSeed.apply(database);
    await closeSession('session-1', 1765422000123);
    final before = await rowsOf(database);
    expect(before['products'], isNotEmpty);
    expect(before['cash_sessions'], isNotEmpty);

    // Act — copied while the app is open, and put back as the guide says: with
    // the app closed, over the database, with its name.
    await dataSource.copyInto(file('licoreria-2026-12-10.sqlite'));
    await database.close();
    file('licoreria-2026-12-10.sqlite').copySync(file('licoreria.sqlite').path);
    final restored = AppDatabase(
      NativeDatabase.createInBackground(file('licoreria.sqlite')),
    );
    addTearDown(restored.close);

    // Assert
    expect(await rowsOf(restored), before);
    await restored.close();
  });

  test('ADR-0041: a copy asked for in the middle of a sale should not hold '
      'half of it', () async {
    // Arrange
    Future<void> addCategory(String key) => database.customStatement(
      'INSERT INTO categories (id, created_at, updated_at, name, sort_order) '
      'VALUES (?, 1, 1, ?, 1)',
      [key, key],
    );
    late Future<void> copy;

    // Act
    await database.transaction(() async {
      await addCategory('first');
      copy = Zone.root.run(
        () => dataSource.copyInto(file('licoreria-2026-12-10.sqlite')),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await addCategory('second');
    });
    await copy;

    // Assert — it waited for both.
    final copied = AppDatabase(
      NativeDatabase(file('licoreria-2026-12-10.sqlite')),
    );
    final rows = await copied.select(copied.categoriesTable).get();
    await copied.close();
    expect(rows.map((row) => row.id).toSet(), {'first', 'second'});
  });

  test(
    'a copy that cannot be written should say that the copy failed',
    () async {
      await expectLater(
        dataSource.copyInto(file('no/copia.sqlite')),
        throwsA(
          isA<PersistenceError>().having(
            (e) => e.message,
            'message',
            BackupStrings.copyFailed,
          ),
        ),
      );
    },
  );

  test('a damaged database should say so, not that the copy failed', () async {
    // Arrange — all but its first page overwritten, with the app closed.
    await DemoSeed.apply(database);
    await database.close();
    final bytes = file('licoreria.sqlite').readAsBytesSync();
    bytes.fillRange(4096, bytes.length, 0x5A);
    file('damaged.sqlite').writeAsBytesSync(bytes);
    final damaged = AppDatabase(
      NativeDatabase.createInBackground(file('damaged.sqlite')),
    );

    addTearDown(damaged.close);

    // Act & Assert — the copy, and what is read before it.
    final source = BackupLocalDataSource(damaged, FakeClock());
    for (final operation in [
      () => source.copyInto(file('copia.sqlite')),
      source.hasData,
      source.lastCloseAt,
      source.cutoffMinutes,
    ]) {
      await expectLater(
        operation(),
        throwsA(
          isA<PersistenceError>().having(
            (e) => e.message,
            'message',
            AppStrings.persistenceCorrupted,
          ),
        ),
      );
    }
    await damaged.close();
  });

  test('BR-123: should know whether there is anything to lose, and when the '
      'last session closed', () async {
    // Arrange
    expect(await dataSource.hasData(), isFalse);
    expect(await dataSource.lastCloseAt(), isNull);

    // Act
    await DemoSeed.apply(database);
    await closeSession('later', 1765422000123);
    await closeSession('earlier', 1765300000000);

    // Assert — to the second, as a file's date.
    expect(await dataSource.hasData(), isTrue);
    expect(await dataSource.cutoffMinutes(), 300);
    expect(
      await dataSource.lastCloseAt(),
      DateTime.fromMillisecondsSinceEpoch(1765422000000),
    );
  });

  test('BR-123: a close dated after now, from when the clock was ahead, should '
      'not hide the ones that come', () async {
    // Arrange
    await DemoSeed.apply(database);
    final ahead = tenAm.add(const Duration(days: 365));
    await closeSession('ahead', ahead.millisecondsSinceEpoch);
    final closes = StreamIterator(dataSource.watchLastClose());
    addTearDown(closes.cancel);
    await closes.moveNext();
    expect(closes.current, isNull);

    // Act
    await closeSession('today', tenAm.millisecondsSinceEpoch);

    // Assert
    await closes.moveNext();
    expect(closes.current, tenAm);
    expect(await dataSource.lastCloseAt(), tenAm);
  });

  test('BR-123: should say each time a session closes', () async {
    // Arrange
    await DemoSeed.apply(database);
    final closes = StreamIterator(dataSource.watchLastClose());
    addTearDown(closes.cancel);

    // Act & Assert — the first one on listening.
    await closes.moveNext();
    expect(closes.current, isNull);
    await closeSession('session-1', 1765422000000);
    await closes.moveNext();
    expect(closes.current, DateTime.fromMillisecondsSinceEpoch(1765422000000));
  });
}
