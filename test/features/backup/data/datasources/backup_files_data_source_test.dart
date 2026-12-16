import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/backup/constants/backup_strings.dart';
import 'package:licoreria_system/features/backup/data/datasources/backup_files_data_source.dart';
import 'package:licoreria_system/features/backup/domain/entities/usb_drive.dart';
import 'package:sqlite3/sqlite3.dart';

/// The folder of copies — BR-123, and the one on the stick — BR-124. Real
/// files, real databases.
void main() {
  late Directory root;
  late BackupFilesDataSource files;
  late UsbDrive stick;

  final day = DateTime(2026, 12, 10);
  final takenAt = DateTime(2026, 12, 10, 22, 40, 5);

  /// Writes a small database that holds [value].
  Future<void> Function(File) writing(String value) => (destination) async {
    sqlite3.open(destination.path)
      ..execute('CREATE TABLE t (v TEXT)')
      ..execute('INSERT INTO t VALUES (?)', [value])
      ..close();
  };

  String valueIn(Directory directory, String name) {
    final database = sqlite3.open(
      '${directory.path}/$name',
      mode: OpenMode.readOnly,
    );
    final value = database.select('SELECT v FROM t').first['v'] as String;
    database.close();
    return value;
  }

  List<String> namesIn(Directory directory) => [
    for (final entry in directory.listSync())
      entry.path.split(Platform.pathSeparator).last,
  ]..sort();

  Future<String?> store(DateTime businessDay, {String value = 'x'}) =>
      files.store(
        businessDay: businessDay,
        takenAt: businessDay.add(const Duration(hours: 22)),
        write: writing(value),
      );

  Matcher failsSaying(String message) => throwsA(
    isA<PersistenceError>().having((e) => e.message, 'message', message),
  );

  setUp(() {
    root = Directory.systemTemp.createTempSync('licoreria ñ ');
    files = BackupFilesDataSource(
      Directory('${root.path}${Platform.pathSeparator}backups'),
    );
    final drive = Directory('${root.path}${Platform.pathSeparator}usb')
      ..createSync();
    stick = UsbDrive(root: drive.path, label: null, hasBackups: false);
  });

  tearDown(() => root.deleteSync(recursive: true));

  test('BR-123: should name the copy after its business day, and date it when '
      'it was made', () async {
    expect(files.copyTimes(today: day), isEmpty);

    await files.store(businessDay: day, takenAt: takenAt, write: writing('a'));

    expect(namesIn(files.directory), ['licoreria-2026-12-10.sqlite']);
    expect(files.copyTimes(today: day), [takenAt]);
  });

  test('BR-123: the second copy of a day should take the place of the '
      'first', () async {
    await store(day, value: 'morning');
    await store(day, value: 'night');

    expect(namesIn(files.directory), ['licoreria-2026-12-10.sqlite']);
    expect(valueIn(files.directory, 'licoreria-2026-12-10.sqlite'), 'night');
  });

  test('BR-123: should keep the last 14 days, and not touch what is not a '
      'daily copy', () async {
    // Arrange
    files.directory.createSync();
    const others = [
      'antes-licoreria-2026-11-01.sqlite',
      'licoreria-2026-11-01.sqlite.bak',
      'notas.txt',
      'pre-v8-2026.sqlite',
    ];
    for (final name in others) {
      File('${files.directory.path}/$name').createSync();
    }

    // Act
    for (var i = 1; i <= 16; i++) {
      await store(DateTime(2026, 12, i));
    }

    // Assert
    expect(
      namesIn(files.directory),
      unorderedEquals([
        ...others,
        for (var i = 3; i <= 16; i++)
          'licoreria-2026-12-${'$i'.padLeft(2, '0')}.sqlite',
      ]),
    );
  });

  test('BR-123: with the clock behind, the new copy should stay, here and on '
      'the stick, and so should the ones dated later', () async {
    // Arrange — two weeks of copies in both places.
    final onStick = BackupFilesDataSource.directoryOn(stick.root);
    final later = [
      for (var i = 1; i <= 14; i++)
        'licoreria-2026-12-${'$i'.padLeft(2, '0')}.sqlite',
    ];
    for (var i = 1; i <= 14; i++) {
      await store(DateTime(2026, 12, i));
      await files.copyNewestTo(stick, today: DateTime(2026, 12, i));
    }

    // Act
    final wrongDay = DateTime(2020);
    await store(wrongDay, value: 'new');
    await files.copyNewestTo(stick, today: wrongDay);

    // Assert
    for (final directory in [files.directory, onStick]) {
      expect(namesIn(directory), ['licoreria-2020-01-01.sqlite', ...later]);
      expect(valueIn(directory, 'licoreria-2020-01-01.sqlite'), 'new');
    }
  });

  test('BR-123: the copies dated after today should not take the place of the '
      'last 14 days', () async {
    for (var i = 1; i <= 14; i++) {
      await store(DateTime(2027, 1, i));
    }

    for (var i = 1; i <= 15; i++) {
      await store(DateTime(2026, 12, i));
    }

    expect(namesIn(files.directory), [
      for (var i = 2; i <= 15; i++)
        'licoreria-2026-12-${'$i'.padLeft(2, '0')}.sqlite',
      for (var i = 1; i <= 14; i++)
        'licoreria-2027-01-${'$i'.padLeft(2, '0')}.sqlite',
    ]);
  });

  test('BR-123, BR-124: an old copy that cannot be deleted should not make the '
      'new one fail, nor keep the others', () async {
    // Arrange — Windows does not delete what another program has open.
    final onStick = BackupFilesDataSource.directoryOn(stick.root);
    for (var i = 1; i <= 14; i++) {
      await store(DateTime(2026, 11, i));
      await files.copyNewestTo(stick, today: DateTime(2026, 11, i));
    }
    const oldest = 'licoreria-2026-11-01.sqlite';
    final held = [
      for (final directory in [files.directory, onStick])
        File('${directory.path}/$oldest').openSync(),
    ];

    // Act
    final List<String?> problems;
    try {
      problems = [
        await store(day),
        (await files.copyNewestTo(stick, today: day)).problem,
      ];
    } finally {
      for (final file in held) {
        file.closeSync();
      }
    }

    // Assert
    expect(problems, everyElement(contains(oldest)));
    for (final directory in [files.directory, onStick]) {
      expect(namesIn(directory), contains('licoreria-2026-12-10.sqlite'));
      expect(namesIn(directory), contains(oldest));
    }

    // And it goes with the next one.
    expect(await store(DateTime(2026, 12, 11)), isNull);
    expect(namesIn(files.directory), hasLength(14));
  }, skip: !Platform.isWindows);

  test('BR-123: a copy that comes out damaged should be thrown away, and the '
      'good one of the day stay', () async {
    // Arrange
    await store(day, value: 'good');

    // Act & Assert
    await expectLater(
      files.store(
        businessDay: day,
        takenAt: takenAt,
        write: (destination) async =>
            destination.writeAsStringSync('not a database ' * 200),
      ),
      failsSaying(BackupStrings.copyDamaged),
    );
    expect(namesIn(files.directory), ['licoreria-2026-12-10.sqlite']);
    expect(valueIn(files.directory, 'licoreria-2026-12-10.sqlite'), 'good');
  });

  test('BR-123: a write that fails should leave nothing behind', () async {
    await expectLater(
      files.store(
        businessDay: day,
        takenAt: takenAt,
        write: (destination) async {
          destination.writeAsStringSync('half');
          throw const AppError.persistence(
            message: 'lleno',
            code: null,
            context: null,
          );
        },
      ),
      failsSaying('lleno'),
    );
    expect(namesIn(files.directory), isEmpty);
  });

  test(
    'prohibition 5: half a copy that cannot be deleted should be said next to '
    'why the copy failed',
    () async {
      // Arrange — Windows does not delete what another program has open.
      late RandomAccessFile held;

      // Act
      Object? error;
      try {
        await files.store(
          businessDay: day,
          takenAt: takenAt,
          write: (destination) async {
            held = destination.openSync(mode: FileMode.writeOnly);
            throw const FileSystemException('cut short');
          },
        );
      } on AppError catch (caught) {
        error = caught;
      } finally {
        held.closeSync();
      }

      // Assert
      expect(
        error,
        isA<PersistenceError>()
            .having((e) => e.message, 'message', BackupStrings.copyFailed)
            .having(
              (e) => e.context,
              'context',
              allOf(contains('cut short'), contains('Cannot delete file')),
            ),
      );
    },
    skip: !Platform.isWindows,
  );

  test('BR-123: half a copy, from a PC turned off in the middle, should not '
      'stop the next one', () async {
    files.directory.createSync();
    File('${files.directory.path}/copying.tmp').writeAsStringSync('half');

    await store(day);

    expect(namesIn(files.directory), ['licoreria-2026-12-10.sqlite']);
  });

  test('BR-124: should put the newest copy on the stick, in a folder of its '
      'own', () async {
    // Arrange
    File('${stick.root}/fotos.txt').createSync();
    await store(DateTime(2026, 12, 9), value: 'old');
    await store(day, value: 'new');

    // Act
    await files.copyNewestTo(stick, today: day);

    // Assert
    final onStick = BackupFilesDataSource.directoryOn(stick.root);
    expect(namesIn(Directory(stick.root)), ['LicoreriaSystem', 'fotos.txt']);
    expect(namesIn(onStick), ['licoreria-2026-12-10.sqlite']);
    expect(valueIn(onStick, 'licoreria-2026-12-10.sqlite'), 'new');
    expect(BackupFilesDataSource(onStick).copyTimes(today: day), [
      DateTime(2026, 12, 10, 22),
    ]);
  });

  test('BR-124: should answer when the copy it put on the stick was made, days '
      'ago if no newer one could be made', () async {
    // Arrange — the last copy here is from three days ago.
    await store(DateTime(2026, 12, 7));

    // Act
    final copy = await files.copyNewestTo(stick, today: day);

    // Assert
    expect(copy.takenAt, DateTime(2026, 12, 7, 22));
    expect(copy.problem, isNull);
  });

  test(
    'BR-124: a copy dated after today, from when the clock was ahead, should '
    'not go to the stick nor be taken for the last one',
    () async {
      // Arrange
      await store(DateTime(2027, 3), value: 'clock ahead');
      await store(day, value: 'today');

      // Act
      await files.copyNewestTo(stick, today: day);

      // Assert
      final onStick = BackupFilesDataSource.directoryOn(stick.root);
      expect(namesIn(onStick), ['licoreria-2026-12-10.sqlite']);
      expect(valueIn(onStick, 'licoreria-2026-12-10.sqlite'), 'today');
      expect(files.copyTimes(today: day), [DateTime(2026, 12, 10, 22)]);
    },
  );

  test('BR-124: while it copies to the stick, the app should go on, and '
      'nothing be there that the next copy would not clean up', () async {
    // Arrange — big enough to be seen halfway.
    await files.store(
      businessDay: day,
      takenAt: takenAt,
      write: (destination) async => sqlite3.open(destination.path)
        ..execute('CREATE TABLE t (v BLOB)')
        ..execute('INSERT INTO t VALUES (zeroblob(40000000))')
        ..close(),
    );
    final onStick = BackupFilesDataSource.directoryOn(stick.root);
    final seen = <String>{};

    // Act
    var isDone = false;
    final copy = files
        .copyNewestTo(stick, today: day)
        .whenComplete(() => isDone = true);
    while (!isDone) {
      if (onStick.existsSync()) seen.addAll(namesIn(onStick));
      await Future<void>.delayed(Duration.zero);
    }
    await copy;

    // Assert
    expect(seen, contains('copying.tmp'));
    expect(
      seen.difference({'copying.tmp', 'licoreria-2026-12-10.sqlite'}),
      isEmpty,
    );
  });

  test('BR-124: half a copy, from a stick pulled out too soon, should be '
      'cleaned up by the next one', () async {
    final onStick = BackupFilesDataSource.directoryOn(stick.root)
      ..createSync(recursive: true);
    File('${onStick.path}/copying.tmp').writeAsStringSync('half');
    await store(day);

    await files.copyNewestTo(stick, today: day);

    expect(namesIn(onStick), ['licoreria-2026-12-10.sqlite']);
  });

  test('BR-124: a stick that is gone should say so', () async {
    // Arrange — nothing can be created under a file.
    await store(day);
    final gone = File('${root.path}/gone')..createSync();

    // Act & Assert
    await expectLater(
      files.copyNewestTo(
        UsbDrive(root: gone.path, label: null, hasBackups: false),
        today: day,
      ),
      failsSaying(BackupStrings.usbCopyFailed),
    );
  });

  test('a full disk should say so, and no other failure should', () async {
    Future<void> failingWith(int code) => files.store(
      businessDay: day,
      takenAt: takenAt,
      write: (_) async => throw FileSystemException('', '', OSError('', code)),
    );

    await expectLater(
      failingWith(112),
      failsSaying(AppStrings.persistenceDiskFull),
    );
    await expectLater(failingWith(5), failsSaying(BackupStrings.copyFailed));
  });
}
