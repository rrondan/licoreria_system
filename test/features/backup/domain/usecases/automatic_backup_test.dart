import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/backup/domain/entities/backup_schedule.dart';
import 'package:licoreria_system/features/backup/domain/usecases/automatic_backup.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/backup_fixtures.dart';
import '../../../../support/backup_mocks.dart';
import '../../../../support/fake_clock.dart';

/// The copies nobody asks for — BR-123, BR-124.
void main() {
  late MockBackupRepository repository;
  late MockAppLogger logger;
  late FakeClock clock;
  late StreamController<DateTime?> closes;
  late BackupSchedule schedule;
  late AutomaticBackup backup;

  const failure = AppError.persistence(
    message: 'lleno',
    code: null,
    context: null,
  );

  setUp(() {
    repository = MockBackupRepository();
    logger = MockAppLogger();
    clock = FakeClock();
    closes = StreamController();
    schedule = buildSchedule(lastCopyAt: tenAm);
    when(repository.watchLastClose).thenAnswer((_) => closes.stream);
    when(repository.readSchedule).thenAnswer((_) async => Success(schedule));
    when(repository.makeCopy).thenAnswer((_) async {
      schedule = schedule.copyWith(lastCopyAt: clock.now());
      return const Success(null);
    });
    when(repository.connectedUsbDrives)
        .thenAnswer((_) async => const Success([knownStick, newStick]));
    when(() => repository.copyToUsb(knownStick))
        .thenAnswer((_) async => const Success(null));
    when(repository.usbFailure).thenAnswer((_) async => const Success(null));
    backup = AutomaticBackup(repository, clock, logger);
  });

  tearDown(() async {
    await backup.stop();
    unawaited(closes.close());
  });

  test('BR-123: should copy when a session closes, and only then', () async {
    // Arrange
    await backup.start();
    closes.add(null);
    await pumpEventQueue();
    verifyNever(repository.makeCopy);

    // Act
    clock.current = tenAm.add(const Duration(hours: 12));
    schedule = schedule.copyWith(lastCloseAt: clock.current);
    closes.add(clock.current);
    await pumpEventQueue();

    // Assert
    verify(repository.makeCopy).called(1);
  });

  test('BR-123: should copy on start when the last copy is of an earlier '
      'day', () async {
    schedule = buildSchedule(
      lastCopyAt: tenAm.subtract(const Duration(days: 1)),
    );

    await backup.start();
    closes.add(null);
    await pumpEventQueue();

    verify(repository.makeCopy).called(1);
  });

  test('BR-123: should look again while the app stays open, and try again '
      'what failed', () async {
    // Arrange
    backup = AutomaticBackup(
      repository,
      clock,
      logger,
      checkEvery: const Duration(milliseconds: 5),
    );
    schedule = buildSchedule();
    var attempts = 0;
    final copied = Completer<void>();
    when(repository.makeCopy).thenAnswer((_) async {
      attempts++;
      if (attempts < 3) return const Error(failure);
      schedule = schedule.copyWith(lastCopyAt: clock.now());
      copied.complete();
      return const Success(null);
    });

    // Act — no close at all.
    await backup.start();
    await copied.future.timeout(const Duration(seconds: 5));
    await Future<void>.delayed(const Duration(milliseconds: 30));

    // Assert — and no more once it worked.
    expect(attempts, 3);
  });

  test('BR-124: should also copy to a stick that already holds copies, and '
      'never to another', () async {
    schedule = buildSchedule();

    await backup.check();

    verifyInOrder([
      () => repository.makeCopy(),
      () => repository.copyToUsb(knownStick),
    ]);
    verifyNever(() => repository.copyToUsb(newStick));
  });

  test('BR-124: with no copy missing from the stick, should send it nothing '
      'when the copy failed or was not due', () async {
    await backup.check();
    schedule = buildSchedule();
    when(repository.makeCopy).thenAnswer((_) async => const Error(failure));
    await backup.check();

    verifyNever(repository.connectedUsbDrives);
  });

  test('BR-124: should try again the copy that did not reach the stick, with '
      'no new copy, and not once it worked', () async {
    // Arrange — nothing is due.
    when(repository.usbFailure).thenAnswer((_) async => const Success('lleno'));

    // Act
    await backup.check();

    // Assert
    verify(() => repository.copyToUsb(knownStick)).called(1);
    verifyNever(() => repository.copyToUsb(newStick));
    verifyNever(repository.makeCopy);

    when(repository.usbFailure).thenAnswer((_) async => const Success(null));
    await backup.check();
    verifyNever(() => repository.copyToUsb(knownStick));
  });

  group(
    'BR-124: the copy that did not reach the stick should be tried again',
    () {
      setUp(() {
        when(repository.usbFailure)
            .thenAnswer((_) async => const Success('lleno'));
      });

      test('while the copy here fails', () async {
        // Arrange — the last copy here is from yesterday, today's is due, and
        // the disk here is full.
        schedule = buildSchedule(
          lastCopyAt: tenAm.subtract(const Duration(days: 1)),
        );
        when(repository.makeCopy).thenAnswer((_) async => const Error(failure));

        // Act
        await backup.check();

        // Assert — the newest copy here, yesterday's, goes to the stick.
        verify(repository.makeCopy).called(1);
        verify(() => repository.copyToUsb(knownStick)).called(1);
        verifyNever(() => repository.copyToUsb(newStick));
      });

      test('while whether a copy is due cannot be read', () async {
        // Arrange
        when(repository.readSchedule)
            .thenAnswer((_) async => const Error(failure));

        // Act
        await backup.check();

        // Assert
        verifyNever(repository.makeCopy);
        verify(() => repository.copyToUsb(knownStick)).called(1);
      });
    },
  );

  test('BR-123: not knowing whether the stick failed should only be '
      'logged', () async {
    when(repository.usbFailure).thenAnswer((_) async => const Error(failure));

    await backup.check();

    verify(() => logger.w(any(), error: failure)).called(1);
    verifyNever(repository.connectedUsbDrives);
  });

  test('BR-124: sticks that cannot be listed should be logged, and the copy '
      'here stay made', () async {
    schedule = buildSchedule();
    when(repository.connectedUsbDrives)
        .thenAnswer((_) async => const Error(failure));

    await backup.check();

    verify(repository.makeCopy).called(1);
    verify(() => logger.w(any(), error: failure)).called(1);
    verifyNever(() => repository.copyToUsb(knownStick));
  });

  test('BR-125: should have the status read again, for the week that went '
      'by', () async {
    await backup.check();

    verify(repository.refresh).called(1);
  });

  test('should not miss a close in the middle of a copy', () async {
    // Arrange
    schedule = buildSchedule();
    final copying = Completer<Result<void, AppError>>();
    when(repository.makeCopy).thenAnswer((_) {
      schedule = schedule.copyWith(lastCopyAt: clock.now());
      return copying.future;
    });
    final first = backup.check();
    await pumpEventQueue();

    // Act — it closes while the first copy is being written.
    clock.current = tenAm.add(const Duration(minutes: 1));
    schedule = schedule.copyWith(lastCloseAt: clock.current);
    await backup.check();
    copying.complete(const Success(null));
    await first;

    // Assert
    verify(repository.makeCopy).called(2);
  });

  test('should log what it cannot read, and copy nothing', () async {
    // Arrange
    when(repository.readSchedule).thenAnswer((_) async => const Error(failure));

    // Act
    await backup.start();
    closes.addError(Exception('db'));
    await backup.check();

    // Assert
    verify(() => logger.e(any(), error: failure)).called(1);
    verify(
      () => logger.e(
        any(),
        error: any(named: 'error', that: isA<Exception>()),
        stackTrace: any(named: 'stackTrace', that: isNotNull),
      ),
    ).called(1);
    verifyNever(repository.makeCopy);
  });
}
