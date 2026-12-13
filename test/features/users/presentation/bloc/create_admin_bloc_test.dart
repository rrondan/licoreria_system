import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/user.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/domain/entities/first_admin_draft.dart';
import 'package:licoreria_system/features/users/domain/usecases/prepare_first_admin_usecase.dart';
import 'package:licoreria_system/features/users/domain/usecases/start_session_usecase.dart';
import 'package:licoreria_system/features/users/presentation/bloc/create_admin_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/user_fixtures.dart';
import '../../../../support/users_mocks.dart';

void main() {
  late MockPrepareFirstAdminUseCase prepare;
  late MockCreateFirstAdminUseCase createFirstAdmin;
  late CurrentUser currentUser;

  const params = PrepareFirstAdminParams(name: 'Rosa', pin: '1234');
  const draft = FirstAdminDraft(
    name: 'Rosa',
    pin: '1234',
    recoveryCode: 'ABCD-EFGH-2345',
  );
  const submitted = CreateAdminEvent.submitted(
    name: 'Rosa',
    pin: '1234',
    pinConfirmation: '1234',
  );
  const diskError = AppError.persistence(
    message: 'No se pudo guardar.',
    code: '10',
    context: 'insertFirstAdmin',
  );

  setUpAll(() {
    registerFallbackValue(params);
    registerFallbackValue(draft);
  });

  setUp(() {
    prepare = MockPrepareFirstAdminUseCase();
    createFirstAdmin = MockCreateFirstAdminUseCase();
    currentUser = CurrentUser();
    when(() => prepare(params)).thenAnswer((_) async => const Success(draft));
  });

  CreateAdminBloc build() => CreateAdminBloc(
    prepare,
    createFirstAdmin,
    StartSessionUseCase(currentUser),
  );

  blocTest<CreateAdminBloc, CreateAdminState>(
    'should refuse two different PINs without calling the use case',
    build: build,
    act: (bloc) => bloc.add(
      const CreateAdminEvent.submitted(
        name: 'Rosa',
        pin: '1234',
        pinConfirmation: '1243',
      ),
    ),
    expect: () => [
      const CreateAdminState.form(
        errorMessage: UsersStrings.validationPinMismatch,
      ),
    ],
    verify: (_) => verifyNever(() => prepare(any())),
  );

  blocTest<CreateAdminBloc, CreateAdminState>(
    'BR-116: shows the recovery code with nobody saved yet',
    build: build,
    act: (bloc) => bloc.add(submitted),
    expect: () => [
      const CreateAdminState.form(isSaving: true),
      const CreateAdminState.codeIssued(draft),
    ],
    verify: (_) {
      verifyNever(() => createFirstAdmin(any()));
      expect(currentUser.isSignedIn, isFalse);
    },
  );

  blocTest<CreateAdminBloc, CreateAdminState>(
    'BR-116: saves her and signs her in once she has written it down',
    build: build,
    seed: () => const CreateAdminState.codeIssued(draft),
    setUp: () =>
        when(() => createFirstAdmin(draft))
            .thenAnswer((_) async => Success(buildUser())),
    act: (bloc) => bloc.add(const CreateAdminEvent.codeAcknowledged()),
    expect: () => [const CreateAdminState.codeIssued(draft, isSaving: true)],
    verify: (_) => expect(currentUser.value, buildUser()),
  );

  blocTest<CreateAdminBloc, CreateAdminState>(
    'should keep the code she wrote down when saving fails, and save with it '
    'on the next try',
    build: build,
    seed: () => const CreateAdminState.codeIssued(draft),
    setUp: () {
      final answers = [const Error<User, AppError>(diskError)];
      when(() => createFirstAdmin(draft)).thenAnswer(
        (_) async =>
            answers.isEmpty ? Success(buildUser()) : answers.removeLast(),
      );
    },
    act: (bloc) async {
      bloc.add(const CreateAdminEvent.codeAcknowledged());
      await Future<void>.delayed(Duration.zero);
      expect(currentUser.isSignedIn, isFalse);
      bloc.add(const CreateAdminEvent.codeAcknowledged());
    },
    expect: () => [
      const CreateAdminState.codeIssued(draft, isSaving: true),
      const CreateAdminState.codeIssued(
        draft,
        errorMessage: 'No se pudo guardar.',
      ),
      const CreateAdminState.codeIssued(draft, isSaving: true),
    ],
    verify: (_) => expect(currentUser.value, buildUser()),
  );

  test('a second press while she is being saved is dropped', () async {
    // Arrange
    final answer = Completer<Result<User, AppError>>();
    when(() => createFirstAdmin(draft)).thenAnswer((_) => answer.future);
    final bloc = build()..add(submitted);
    addTearDown(bloc.close);
    await pumpEventQueue();

    // Act
    bloc
      ..add(const CreateAdminEvent.codeAcknowledged())
      ..add(const CreateAdminEvent.codeAcknowledged());
    await pumpEventQueue();
    answer.complete(Success(buildUser()));
    await pumpEventQueue();

    // Assert
    verify(() => createFirstAdmin(draft)).called(1);
  });

  blocTest<CreateAdminBloc, CreateAdminState>(
    'should show the refusal and keep the form',
    build: build,
    setUp: () => when(() => prepare(any())).thenAnswer(
      (_) async => const Error(
        AppError.business(
          message: UsersStrings.usersAlreadyExist,
          code: 'INV-24',
          context: 'requireNoUsers',
        ),
      ),
    ),
    act: (bloc) => bloc.add(submitted),
    expect: () => [
      const CreateAdminState.form(isSaving: true),
      const CreateAdminState.form(errorMessage: UsersStrings.usersAlreadyExist),
    ],
  );

  test('S9: the submitted event never shows the PIN', () {
    const event = CreateAdminEvent.submitted(
      name: 'Rosa',
      pin: '4321',
      pinConfirmation: '4321',
    );

    expect(event.toString(), isNot(contains('4321')));
  });
}
