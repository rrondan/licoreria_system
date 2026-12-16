import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/backup/data/datasources/backup_files_data_source.dart';
import 'package:licoreria_system/features/backup/data/datasources/backup_local_data_source.dart';
import 'package:licoreria_system/features/backup/data/datasources/backup_settings_data_source.dart';
import 'package:licoreria_system/features/backup/data/datasources/folder_opener_data_source.dart';
import 'package:licoreria_system/features/backup/data/datasources/usb_drive_data_source.dart';
import 'package:licoreria_system/features/backup/data/repositories/backup_repository_impl.dart';
import 'package:licoreria_system/features/backup/domain/entities/backup_schedule.dart';
import 'package:licoreria_system/features/backup/domain/entities/backup_status.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/backup_fixtures.dart';
import '../../../../support/backup_mocks.dart';
import '../../../../support/fake_clock.dart';

class _MockDatabase extends Mock implements BackupLocalDataSource {}

class _MockFiles extends Mock implements BackupFilesDataSource {}

class _MockUsbDrives extends Mock implements UsbDriveDataSource {}

class _MockSettings extends Mock implements BackupSettingsDataSource {}

class _MockFolders extends Mock implements FolderOpenerDataSource {}

void main() {
  late _MockDatabase database;
  late _MockFiles files;
  late _MockUsbDrives usbDrives;
  late _MockSettings settings;
  late _MockFolders folders;
  late MockAppLogger logger;
  late FakeClock clock;
  late BackupRepositoryImpl repository;
  late List<DateTime> copies;

  /// The app, started again: what was only in memory is gone.
  BackupRepositoryImpl startApp() => BackupRepositoryImpl(
    database,
    files,
    usbDrives,
    settings,
    folders,
    clock,
    logger,
  );

  const failure = AppError.persistence(
    message: 'lleno',
    code: null,
    context: null,
  );

  /// What the stick receives when the copy here was just made.
  UsbCopy copiedNow({String? problem}) =>
      (takenAt: clock.now(), problem: problem);

  When<Future<String?>> whenStoring() => when(
    () => files.store(
      businessDay: any(named: 'businessDay'),
      takenAt: any(named: 'takenAt'),
      write: any(named: 'write'),
    ),
  );

  setUpAll(() {
    registerFallbackValue(tenAm);
    registerFallbackValue((File _) async {});
  });

  setUp(() {
    database = _MockDatabase();
    files = _MockFiles();
    usbDrives = _MockUsbDrives();
    settings = _MockSettings();
    folders = _MockFolders();
    logger = MockAppLogger();
    clock = FakeClock();
    copies = [];
    DateTime? usbCopyAt;
    String? usbFailure;
    when(database.cutoffMinutes).thenAnswer((_) async => 300);
    when(() => files.copyTimes(today: any(named: 'today')))
        .thenAnswer((_) => copies);
    whenStoring().thenAnswer((call) async {
      copies = [...copies, call.namedArguments[#takenAt] as DateTime];
      return null;
    });
    when(() => files.copyNewestTo(knownStick, today: any(named: 'today')))
        .thenAnswer((_) async => copiedNow());
    when(settings.lastUsbCopyAt).thenAnswer((_) async => usbCopyAt);
    when(() => settings.saveLastUsbCopy(any())).thenAnswer((call) async {
      usbCopyAt = call.positionalArguments.single as DateTime;
      usbFailure = null;
    });
    when(settings.usbFailure).thenAnswer((_) async => usbFailure);
    when(() => settings.saveUsbFailure(any())).thenAnswer((call) async {
      usbFailure = call.positionalArguments.single as String;
    });
    repository = startApp();
  });

  /// What the status says from now on.
  Future<List<BackupStatus>> listen() async {
    final seen = <BackupStatus>[];
    final status = repository.watchStatus().listen(seen.add);
    addTearDown(status.cancel);
    await pumpEventQueue();
    return seen;
  }

  test('BR-123: a copy made after midnight should belong to the day '
      'before', () async {
    clock.current = DateTime(2026, 12, 11, 0, 30);

    await repository.makeCopy();

    verify(
      () => files.store(
        businessDay: DateTime(2026, 12, 10),
        takenAt: clock.current,
        write: any(named: 'write'),
      ),
    ).called(1);
  });

  test('BR-123, BR-124: after midnight, today should still be the day before '
      'for the copies too', () async {
    // Arrange
    clock.current = DateTime(2026, 12, 11, 0, 30);
    when(database.hasData).thenAnswer((_) async => true);
    when(database.lastCloseAt).thenAnswer((_) async => null);

    // Act
    await repository.copyToUsb(knownStick);
    await repository.readSchedule();

    // Assert
    final today = DateTime(2026, 12, 10);
    verify(() => files.copyNewestTo(knownStick, today: today)).called(1);
    verify(() => files.copyTimes(today: today)).called(1);
  });

  test('should say each copy as it is made', () async {
    // Arrange
    final seen = await listen();

    // Act
    await repository.makeCopy();
    await pumpEventQueue();
    await repository.copyToUsb(knownStick);
    await pumpEventQueue();

    // Assert
    expect(seen.map((s) => s.lastCopyAt), [null, tenAm, tenAm]);
    expect(seen.map((s) => s.lastUsbCopyAt), [null, null, tenAm]);
  });

  test('BR-125: a failure should stay on the status, and in the log, until a '
      'copy works', () async {
    // Arrange
    final seen = await listen();
    whenStoring().thenThrow(failure);

    // Act
    final result = await repository.makeCopy();
    await pumpEventQueue();

    // Assert — also for whoever looks later.
    expect(result.errorOrNull, failure);
    expect(seen.last.failure, 'lleno');
    expect((await repository.watchStatus().first).failure, 'lleno');
    verify(() => logger.e(any(), error: failure)).called(1);

    whenStoring().thenAnswer((_) async => null);
    await repository.makeCopy();
    await pumpEventQueue();
    expect(seen.last.failure, isNull);
  });

  test(
    'an old copy that cannot be deleted should only go to the log',
    () async {
      // Arrange
      final seen = await listen();
      whenStoring().thenAnswer((_) async => 'en uso');
      when(() => files.copyNewestTo(knownStick, today: any(named: 'today')))
          .thenAnswer((_) async => copiedNow(problem: 'en uso en el USB'));

      // Act
      final results = [
        await repository.makeCopy(),
        await repository.copyToUsb(knownStick),
      ];
      await pumpEventQueue();

      // Assert
      expect(results.map((result) => result.errorOrNull), [null, null]);
      expect(seen.last.failure, isNull);
      expect(seen.last.usbFailure, isNull);
      expect(seen.last.lastUsbCopyAt, tenAm);
      verify(() => logger.w(any(), error: 'en uso')).called(1);
      verify(() => logger.w(any(), error: 'en uso en el USB')).called(1);
    },
  );

  test('BR-125: a copy that does not reach the stick should not count, nor '
      'hide that the one here worked', () async {
    // Arrange
    final seen = await listen();
    when(() => files.copyNewestTo(knownStick, today: any(named: 'today')))
        .thenThrow(failure);

    // Act
    final result = await repository.copyToUsb(knownStick);
    await pumpEventQueue();

    // Assert
    expect(result.errorOrNull, failure);
    expect(seen.last.usbFailure, 'lleno');
    expect(seen.last.failure, isNull);
    expect(seen.last.lastUsbCopyAt, isNull);
    verifyNever(() => settings.saveLastUsbCopy(any()));
  });

  test('BR-125: an old copy that reaches the stick should count from when it '
      'was made, not from when it was sent', () async {
    // Arrange — no copy could be made here for 8 days, and the stick missed
    // the last one.
    final eightDaysAgo = tenAm.subtract(const Duration(days: 8));
    copies = [eightDaysAgo];
    when(() => files.copyNewestTo(knownStick, today: any(named: 'today')))
        .thenThrow(failure);
    await repository.copyToUsb(knownStick);
    when(() => files.copyNewestTo(knownStick, today: any(named: 'today')))
        .thenAnswer((_) async => (takenAt: eightDaysAgo, problem: null));
    final seen = await listen();
    expect(seen.single.usbFailure, 'lleno');

    // Act
    final result = await repository.copyToUsb(knownStick);
    await pumpEventQueue();

    // Assert — what the stick holds is 8 days old: the week is still gone.
    expect(result.errorOrNull, isNull);
    expect(seen.last.lastUsbCopyAt, eightDaysAgo);
    expect(seen.last.isUsbDue, isTrue);
    expect(seen.last.usbFailure, isNull);
  });

  test('BR-125: a copy that did not reach the stick should still be said after '
      'the app starts again, until one works', () async {
    // Arrange
    when(() => files.copyNewestTo(knownStick, today: any(named: 'today')))
        .thenThrow(failure);
    await repository.copyToUsb(knownStick);

    // Act & Assert
    repository = startApp();
    expect((await repository.watchStatus().first).usbFailure, 'lleno');
    expect((await repository.usbFailure()).dataOrNull, 'lleno');

    when(() => files.copyNewestTo(knownStick, today: any(named: 'today')))
        .thenAnswer((_) async => copiedNow());
    await repository.copyToUsb(knownStick);
    expect((await repository.watchStatus().first).usbFailure, isNull);
    repository = startApp();
    expect((await repository.watchStatus().first).usbFailure, isNull);
  });

  test('BR-125: a failure that cannot be kept should be said while the app is '
      'open, and logged', () async {
    // Arrange
    const notSaved = AppError.persistence(
      message: 'no se pudo anotar',
      code: null,
      context: null,
    );
    when(() => files.copyNewestTo(knownStick, today: any(named: 'today')))
        .thenThrow(failure);
    when(() => settings.saveUsbFailure(any())).thenThrow(notSaved);

    // Act
    final result = await repository.copyToUsb(knownStick);

    // Assert
    expect(result.errorOrNull, failure);
    expect((await repository.watchStatus().first).usbFailure, 'lleno');
    verify(() => logger.e(any(), error: notSaved)).called(1);
  });

  test('BR-125: a refresh should say the week that went by, and nothing when '
      'nothing changed', () async {
    // Arrange
    copies = [tenAm];
    final seen = await listen();
    repository.refresh();
    await pumpEventQueue();
    expect(seen.single.isUsbDue, isFalse);

    // Act
    clock.current = tenAm.add(const Duration(days: 7));
    repository.refresh();
    await pumpEventQueue();

    // Assert
    expect(seen.map((s) => s.isUsbDue), [false, true]);
  });

  test('BR-125: after a read that failed, the next good one should be said, '
      'even if it says the same as before', () async {
    // Arrange
    copies = [tenAm];
    final seen = <Object>[];
    final status = repository.watchStatus().listen(seen.add, onError: seen.add);
    addTearDown(status.cancel);
    await pumpEventQueue();
    when(() => files.copyTimes(today: any(named: 'today'))).thenThrow(failure);
    repository.refresh();
    await pumpEventQueue();

    // Act
    when(() => files.copyTimes(today: any(named: 'today')))
        .thenAnswer((_) => copies);
    repository.refresh();
    await pumpEventQueue();

    // Assert
    expect(seen, [isA<BackupStatus>(), failure, seen.first]);
  });

  test('should run one copy at a time, and the next one even if the first '
      'fails', () async {
    // Arrange
    final first = Completer<String?>();
    whenStoring().thenAnswer((_) => first.future);

    // Act
    final copy = repository.makeCopy();
    final toUsb = repository.copyToUsb(knownStick);
    await pumpEventQueue();

    // Assert
    verifyNever(
      () => files.copyNewestTo(knownStick, today: any(named: 'today')),
    );
    first.completeError(failure);
    expect((await copy).errorOrNull, failure);
    expect((await toUsb).errorOrNull, isNull);
    verify(() => files.copyNewestTo(knownStick, today: any(named: 'today')))
        .called(1);
  });

  test('BR-123: should read the schedule from the database and the '
      'folder', () async {
    // Arrange
    copies = [tenAm.subtract(const Duration(days: 1)), tenAm];
    when(database.hasData).thenAnswer((_) async => true);
    when(database.lastCloseAt).thenAnswer((_) async => tenAm);

    // Act
    final result = await repository.readSchedule();

    // Assert
    expect(
      result.dataOrNull,
      BackupSchedule(
        hasData: true,
        lastCopyAt: tenAm,
        lastCloseAt: tenAm,
        cutoffMinutes: 300,
      ),
    );
  });

  test('BR-125: not knowing whether a copy is due should be said, until it is '
      'known again', () async {
    // Arrange
    final seen = await listen();
    when(database.lastCloseAt).thenAnswer((_) async => null);
    when(database.hasData).thenThrow(failure);

    // Act — as `AutomaticBackup` does after each check.
    expect((await repository.readSchedule()).errorOrNull, failure);
    repository.refresh();
    await pumpEventQueue();

    // Assert
    expect(seen.last.failure, 'lleno');

    when(database.hasData).thenAnswer((_) async => true);
    await repository.readSchedule();
    repository.refresh();
    await pumpEventQueue();
    expect(seen.last.failure, isNull);
  });

  test('BR-125: a copy that works should clear not knowing whether one is '
      'due, as it clears a copy that failed', () async {
    // Arrange
    final seen = await listen();
    when(database.lastCloseAt).thenAnswer((_) async => null);
    when(database.hasData).thenThrow(failure);
    await repository.readSchedule();
    repository.refresh();
    await pumpEventQueue();
    expect(seen.last.failure, 'lleno');

    // Act — "Copiar ahora", before the next check.
    final copy = await repository.makeCopy();
    await pumpEventQueue();

    // Assert
    expect(copy.errorOrNull, isNull);
    expect(seen.last.failure, isNull);
  });

  test(
    'BR-125: a copy that failed should still be said when whether one is due '
    'can be read',
    () async {
      whenStoring().thenThrow(failure);
      when(database.hasData).thenAnswer((_) async => true);
      when(database.lastCloseAt).thenAnswer((_) async => null);
      await repository.makeCopy();

      await repository.readSchedule();

      expect((await repository.watchStatus().first).failure, 'lleno');
    },
  );

  test('ADR-0033: should not repeat a close it already said', () async {
    when(database.watchLastClose)
        .thenAnswer((_) => Stream.fromIterable([null, null, tenAm, tenAm]));

    expect(await repository.watchLastClose().toList(), [null, tenAm]);
  });

  test('should open the folder of the copies', () async {
    final folder = Directory('backups');
    when(() => files.directory).thenReturn(folder);
    when(() => folders.open(folder)).thenAnswer((_) async {});

    expect((await repository.openFolder()).errorOrNull, isNull);
    verify(() => folders.open(folder)).called(1);
  });
}
