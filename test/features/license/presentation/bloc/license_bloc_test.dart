import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/license/license_status.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/license/constants/license_strings.dart';
import 'package:licoreria_system/features/license/domain/entities/loaded_license.dart';
import 'package:licoreria_system/features/license/presentation/bloc/license_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/license_fixtures.dart';
import '../../../../support/license_mocks.dart';

void main() {
  late MockLicenseRepository licenses;
  late MockLoadLicenseUseCase load;
  late StreamController<LicenseStatus> status;

  final until = DateTime(2027, 3);
  const none = LicenseStatus.none();
  const ready =
      LicenseState.ready(status: none, pcCode: testPcCode) as LicenseReady;
  const refusal = AppError.business(
    message: 'no vale',
    code: 'BR-128',
    context: null,
  );

  setUp(() {
    licenses = MockLicenseRepository();
    load = MockLoadLicenseUseCase();
    status = StreamController();
    when(licenses.watchStatus).thenAnswer((_) => status.stream);
    when(licenses.readPcCode)
        .thenAnswer((_) async => const Success(testPcCode));
  });

  tearDown(() => unawaited(status.close()));

  LicenseBloc build() => LicenseBloc(licenses, load);

  When<Future<Result<LoadedLicense, AppError>>> whenLoading(String text) =>
      when(() => load(text));

  blocTest<LicenseBloc, LicenseState>(
    'BR-128: should show the code and follow the status',
    build: build,
    act: (bloc) async {
      bloc.add(const LicenseEvent.opened());
      await pumpEventQueue();
      status
        ..add(none)
        ..add(LicenseStatus.active(until: until));
    },
    expect: () => [
      ready,
      ready.copyWith(status: LicenseStatus.active(until: until)),
    ],
  );

  blocTest<LicenseBloc, LicenseState>(
    'BR-128: a code that cannot be read should be said instead, whatever the '
    'status',
    build: build,
    setUp: () => when(licenses.readPcCode).thenAnswer(
      (_) async => const Error(
        AppError.persistence(
          message: LicenseStrings.codeNotRead,
          code: null,
          context: null,
        ),
      ),
    ),
    act: (bloc) async {
      bloc.add(const LicenseEvent.opened());
      await pumpEventQueue();
      status.add(none);
      await pumpEventQueue();
      bloc.add(const LicenseEvent.loadRequested('LIC1'));
    },
    expect: () => [const LicenseState.codeUnreadable()],
    verify: (_) => verifyNever(() => load(any())),
  );

  blocTest<LicenseBloc, LicenseState>(
    'BR-128: a license accepted should say until when',
    build: build,
    setUp: () => whenLoading('texto').thenAnswer(
      (_) async => Success(LoadedLicense(until: until, hasEnded: false)),
    ),
    seed: () => ready.copyWith(refusal: 'antes', isCodeCopied: true),
    act: (bloc) => bloc.add(const LicenseEvent.loadRequested('texto')),
    expect: () => [
      ready.copyWith(isLoading: true),
      ready.copyWith(notice: 'Licencia cargada. Vence el 01/03/2027.'),
    ],
  );

  blocTest<LicenseBloc, LicenseState>(
    'BR-128: an expired one accepted should say that too',
    build: build,
    setUp: () => whenLoading('texto').thenAnswer(
      (_) async => Success(LoadedLicense(until: until, hasEnded: true)),
    ),
    seed: () => ready,
    act: (bloc) => bloc.add(const LicenseEvent.loadRequested('texto')),
    skip: 1,
    expect: () => [
      ready.copyWith(notice: 'Licencia cargada, pero venció el 01/03/2027.'),
    ],
  );

  blocTest<LicenseBloc, LicenseState>(
    'BR-128: a refusal should be said until the text changes',
    build: build,
    setUp: () =>
        whenLoading('texto').thenAnswer((_) async => const Error(refusal)),
    seed: () => ready,
    act: (bloc) async {
      bloc.add(const LicenseEvent.loadRequested('texto'));
      await pumpEventQueue();
      bloc.add(const LicenseEvent.textChanged());
    },
    expect: () => [
      ready.copyWith(isLoading: true),
      ready.copyWith(refusal: 'no vale'),
      ready,
    ],
  );

  test('BR-128: a second load should wait for the first to answer', () async {
    // Arrange
    final answer = Completer<Result<LoadedLicense, AppError>>();
    whenLoading('texto').thenAnswer((_) => answer.future);
    final bloc = build()..emit(ready);
    addTearDown(bloc.close);

    // Act
    bloc
      ..add(const LicenseEvent.loadRequested('texto'))
      ..add(const LicenseEvent.loadRequested('texto'));
    await pumpEventQueue();
    answer.complete(const Error(refusal));
    await pumpEventQueue();

    // Assert
    verify(() => load('texto')).called(1);
  });

  blocTest<LicenseBloc, LicenseState>(
    'should say that the code was copied, and forget what it said when she '
    'leaves',
    build: build,
    seed: () => ready.copyWith(refusal: 'no vale', notice: 'cargada'),
    act: (bloc) => bloc
      ..add(const LicenseEvent.codeCopied())
      ..add(const LicenseEvent.messageDismissed()),
    expect: () => [
      ready.copyWith(refusal: 'no vale', notice: 'cargada', isCodeCopied: true),
      ready,
    ],
  );
}
