import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/backup/constants/backup_strings.dart';
import 'package:licoreria_system/features/backup/domain/entities/backup_status.dart';
import 'package:licoreria_system/features/backup/domain/usecases/copy_to_usb_usecase.dart';
import 'package:licoreria_system/features/backup/domain/usecases/make_backup_usecase.dart';
import 'package:licoreria_system/features/backup/presentation/bloc/backup_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/backup_fixtures.dart';
import '../../../../support/backup_mocks.dart';
import '../../../../support/user_fixtures.dart';

void main() {
  late MockBackupRepository repository;
  late StreamController<BackupStatus> status;

  const failure = AppError.persistence(
    message: 'lleno',
    code: null,
    context: null,
  );
  final ready = BackupState.ready(status: buildBackupStatus()) as BackupReady;

  setUp(() {
    repository = MockBackupRepository();
    status = StreamController();
    when(repository.watchStatus).thenAnswer((_) => status.stream);
    when(repository.makeCopy).thenAnswer((_) async => const Success(null));
    when(() => repository.copyToUsb(knownStick))
        .thenAnswer((_) async => const Success(null));
    when(() => repository.copyToUsb(newStick))
        .thenAnswer((_) async => const Success(null));
  });

  tearDown(() => unawaited(status.close()));

  BackupBloc build() {
    final currentUser = signedInAdmin();
    return BackupBloc(
      repository,
      MakeBackupUseCase(repository, currentUser),
      CopyToUsbUseCase(repository, currentUser),
    );
  }

  blocTest<BackupBloc, BackupState>(
    'should follow the status',
    build: build,
    act: (bloc) async {
      bloc.add(const BackupEvent.opened());
      await pumpEventQueue();
      status
        ..add(ready.status)
        ..add(buildBackupStatus(failure: 'lleno'));
    },
    expect: () => [
      ready,
      BackupState.ready(status: buildBackupStatus(failure: 'lleno')),
    ],
  );

  blocTest<BackupBloc, BackupState>(
    'should say that the status cannot be read, when there is none',
    build: build,
    act: (bloc) async {
      bloc.add(const BackupEvent.opened());
      await pumpEventQueue();
      status.addError(failure);
    },
    expect: () => [const BackupState.failed(BackupStrings.loadFailed)],
  );

  blocTest<BackupBloc, BackupState>(
    'should keep what it shows when the status stops being read, and say so '
    'until it can be read again',
    build: build,
    seed: () => ready.copyWith(errorMessage: 'lleno'),
    act: (bloc) async {
      bloc.add(const BackupEvent.opened());
      await pumpEventQueue();
      status
        ..addError(failure)
        ..add(ready.status);
    },
    // What a button answered is another matter, and stays.
    expect: () => [
      ready.copyWith(errorMessage: 'lleno', isStale: true),
      ready.copyWith(errorMessage: 'lleno'),
    ],
  );

  blocTest<BackupBloc, BackupState>(
    'BR-123: "Copiar ahora" should copy and say so',
    build: build,
    seed: () => ready,
    act: (bloc) => bloc.add(const BackupEvent.copyRequested()),
    expect: () => [
      ready.copyWith(running: BackupTask.toFolder),
      ready.copyWith(notice: BackupStrings.copied),
    ],
  );

  blocTest<BackupBloc, BackupState>(
    'should say why a copy failed',
    setUp: () =>
        when(repository.makeCopy).thenAnswer((_) async => const Error(failure)),
    build: build,
    seed: () => ready,
    act: (bloc) => bloc.add(const BackupEvent.copyRequested()),
    expect: () => [
      ready.copyWith(running: BackupTask.toFolder),
      ready.copyWith(errorMessage: 'lleno'),
    ],
  );

  blocTest<BackupBloc, BackupState>(
    'should ignore a second tap while one copies',
    build: build,
    seed: () => ready.copyWith(running: BackupTask.toUsb),
    act: (bloc) => bloc
      ..add(const BackupEvent.copyRequested())
      ..add(const BackupEvent.usbCopyRequested())
      ..add(const BackupEvent.driveChosen(knownStick)),
    expect: () => const <BackupState>[],
    verify: (_) {
      verifyNever(repository.makeCopy);
      verifyNever(repository.connectedUsbDrives);
    },
  );

  blocTest<BackupBloc, BackupState>(
    'BR-124: with one stick, "Copiar a USB" should copy to it at once',
    setUp: () =>
        when(repository.connectedUsbDrives)
            .thenAnswer((_) async => const Success([newStick])),
    build: build,
    seed: () => ready,
    act: (bloc) => bloc.add(const BackupEvent.usbCopyRequested()),
    expect: () => [
      ready.copyWith(running: BackupTask.toUsb),
      ready.copyWith(
        notice: 'Copia guardada en Memoria USB (F:). Ya puedes retirarla.',
      ),
    ],
    verify: (_) => verify(() => repository.copyToUsb(newStick)).called(1),
  );

  blocTest<BackupBloc, BackupState>(
    'BR-124: with several, it should ask which, and copy to that one',
    setUp: () =>
        when(repository.connectedUsbDrives)
            .thenAnswer((_) async => const Success([knownStick, newStick])),
    build: build,
    seed: () => ready,
    act: (bloc) async {
      bloc.add(const BackupEvent.usbCopyRequested());
      await pumpEventQueue();
      verifyNever(() => repository.copyToUsb(knownStick));
      bloc.add(const BackupEvent.driveChosen(knownStick));
    },
    expect: () => [
      ready.copyWith(running: BackupTask.toUsb),
      ready.copyWith(drives: const [knownStick, newStick]),
      ready.copyWith(running: BackupTask.toUsb),
      ready.copyWith(
        notice: 'Copia guardada en VENTAS (E:). Ya puedes retirarla.',
      ),
    ],
    verify: (_) => verifyNever(() => repository.copyToUsb(newStick)),
  );

  blocTest<BackupBloc, BackupState>(
    'BR-124: with none, it should say what to do',
    setUp: () =>
        when(repository.connectedUsbDrives)
            .thenAnswer((_) async => const Success([])),
    build: build,
    seed: () => ready,
    act: (bloc) => bloc.add(const BackupEvent.usbCopyRequested()),
    expect: () => [
      ready.copyWith(running: BackupTask.toUsb),
      ready.copyWith(errorMessage: BackupStrings.noUsb),
    ],
  );

  blocTest<BackupBloc, BackupState>(
    'should say that the sticks could not be listed',
    setUp: () =>
        when(repository.connectedUsbDrives)
            .thenAnswer((_) async => const Error(failure)),
    build: build,
    seed: () => ready,
    act: (bloc) => bloc.add(const BackupEvent.usbCopyRequested()),
    expect: () => [
      ready.copyWith(running: BackupTask.toUsb),
      ready.copyWith(errorMessage: 'lleno'),
    ],
  );

  blocTest<BackupBloc, BackupState>(
    'should keep the status that arrives in the middle of a copy',
    setUp: () => when(repository.makeCopy).thenAnswer((_) async {
      status.add(buildBackupStatus(isUsbDue: true));
      await pumpEventQueue();
      return const Success(null);
    }),
    build: build,
    seed: () => ready,
    act: (bloc) async {
      bloc.add(const BackupEvent.opened());
      await pumpEventQueue();
      bloc.add(const BackupEvent.copyRequested());
    },
    wait: const Duration(milliseconds: 20),
    expect: () => [
      ready.copyWith(running: BackupTask.toFolder),
      BackupState.ready(
        status: buildBackupStatus(isUsbDue: true),
        running: BackupTask.toFolder,
      ),
      BackupState.ready(
        status: buildBackupStatus(isUsbDue: true),
        notice: BackupStrings.copied,
      ),
    ],
  );

  blocTest<BackupBloc, BackupState>(
    '"Abrir carpeta" should say only that it failed',
    setUp: () =>
        when(repository.openFolder)
            .thenAnswer((_) async => const Error(failure)),
    build: build,
    seed: () => ready,
    act: (bloc) async {
      bloc.add(const BackupEvent.folderRequested());
      await pumpEventQueue();
      when(repository.openFolder).thenAnswer((_) async => const Success(null));
      bloc.add(const BackupEvent.folderRequested());
    },
    expect: () => [ready.copyWith(errorMessage: 'lleno')],
  );

  blocTest<BackupBloc, BackupState>(
    'leaving the screen should clear what it said',
    build: build,
    seed: () => ready.copyWith(
      errorMessage: 'lleno',
      notice: 'x',
      drives: const [knownStick, newStick],
    ),
    act: (bloc) => bloc.add(const BackupEvent.messageDismissed()),
    expect: () => [ready],
  );
}
