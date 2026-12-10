import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/user_role.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/domain/usecases/sign_in_usecase.dart';
import 'package:licoreria_system/features/users/presentation/bloc/sign_in_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/user_fixtures.dart';
import '../../../../support/users_mocks.dart';

void main() {
  late MockUsersRepository repository;
  late MockSignInUseCase signIn;

  final admin = buildUser();
  final assistant = buildUser(
    id: 'user-assistant',
    name: 'Luis',
    role: UserRole.assistant,
  );
  final former = buildUser(
    id: 'user-former',
    name: 'Ex',
    role: UserRole.assistant,
    isActive: false,
  );

  setUpAll(() {
    registerFallbackValue(const SignInParams(userId: '', pin: ''));
  });

  setUp(() {
    repository = MockUsersRepository();
    signIn = MockSignInUseCase();
  });

  SignInBloc build() => SignInBloc(repository, signIn);

  blocTest<SignInBloc, SignInState>(
    'should offer only the active users, with nobody picked',
    build: build,
    setUp: () =>
        when(() => repository.watchUsers())
            .thenAnswer((_) => Stream.value([admin, assistant, former])),
    act: (bloc) => bloc.add(const SignInEvent.opened()),
    expect: () => [
      SignInState.ready(users: [admin, assistant]),
    ],
  );

  blocTest<SignInBloc, SignInState>(
    'should pick the only user straight away — there is nothing to choose',
    build: build,
    setUp: () =>
        when(() => repository.watchUsers())
            .thenAnswer((_) => Stream.value([admin])),
    act: (bloc) => bloc.add(const SignInEvent.opened()),
    expect: () => [
      SignInState.ready(users: [admin], selected: admin),
    ],
  );

  blocTest<SignInBloc, SignInState>(
    'should report no users, so the page sends her to create the administrator',
    build: build,
    setUp: () =>
        when(() => repository.watchUsers()).thenAnswer((_) => Stream.value([])),
    act: (bloc) => bloc.add(const SignInEvent.opened()),
    expect: () => [const SignInState.ready(users: [])],
  );

  blocTest<SignInBloc, SignInState>(
    'BR-111: the fourth digit submits the PIN of the picked user',
    build: build,
    setUp: () => when(
      () => signIn(const SignInParams(userId: 'user-assistant', pin: '5678')),
    ).thenAnswer((_) async => Success(assistant)),
    seed: () => SignInState.ready(users: [admin, assistant]),
    act: (bloc) => bloc
      ..add(const SignInEvent.userPicked('user-assistant'))
      ..add(const SignInEvent.digitEntered('5'))
      ..add(const SignInEvent.digitEntered('6'))
      ..add(const SignInEvent.digitEntered('7'))
      ..add(const SignInEvent.digitEntered('8')),
    expect: () => [
      SignInState.ready(users: [admin, assistant], selected: assistant),
      SignInState.ready(
        users: [admin, assistant],
        selected: assistant,
        pin: '5',
      ),
      SignInState.ready(
        users: [admin, assistant],
        selected: assistant,
        pin: '56',
      ),
      SignInState.ready(
        users: [admin, assistant],
        selected: assistant,
        pin: '567',
      ),
      SignInState.ready(
        users: [admin, assistant],
        selected: assistant,
        pin: '5678',
        isChecking: true,
      ),
      SignInState.ready(users: [admin, assistant], selected: assistant),
    ],
    verify: (_) => verify(
      () => signIn(const SignInParams(userId: 'user-assistant', pin: '5678')),
    ).called(1),
  );

  blocTest<SignInBloc, SignInState>(
    'BR-111: a wrong PIN clears the dots and says so',
    build: build,
    setUp: () => when(() => signIn(any())).thenAnswer(
      (_) async => const Error(
        AppError.business(
          message: UsersStrings.wrongPin,
          code: 'BR-111',
          context: 'verifyPin',
        ),
      ),
    ),
    seed: () => SignInState.ready(users: [admin], selected: admin, pin: '123'),
    act: (bloc) => bloc.add(const SignInEvent.digitEntered('9')),
    expect: () => [
      SignInState.ready(
        users: [admin],
        selected: admin,
        pin: '1239',
        isChecking: true,
      ),
      SignInState.ready(
        users: [admin],
        selected: admin,
        errorMessage: UsersStrings.wrongPin,
      ),
    ],
  );

  blocTest<SignInBloc, SignInState>(
    'should ignore digits while a PIN is being checked',
    build: build,
    seed: () => SignInState.ready(
      users: [admin],
      selected: admin,
      pin: '1234',
      isChecking: true,
    ),
    act: (bloc) => bloc
      ..add(const SignInEvent.digitEntered('5'))
      ..add(const SignInEvent.digitRemoved()),
    expect: () => <SignInState>[],
  );

  blocTest<SignInBloc, SignInState>(
    'should delete the last digit, and go back to the list of names',
    build: build,
    seed: () => SignInState.ready(
      users: [admin, assistant],
      selected: admin,
      pin: '12',
    ),
    act: (bloc) => bloc
      ..add(const SignInEvent.digitRemoved())
      ..add(const SignInEvent.userCleared()),
    expect: () => [
      SignInState.ready(users: [admin, assistant], selected: admin, pin: '1'),
      SignInState.ready(users: [admin, assistant]),
    ],
  );

  group('S9: nothing typed reaches a log', () {
    test('a digit event shows its name only', () {
      expect(
        const SignInEvent.digitEntered('7').toString(),
        isNot(contains('7')),
      );
    });

    test('the state counts the digits and never shows them', () {
      final state = SignInState.ready(
        users: [buildUser()],
        selected: buildUser(),
        pin: '432',
      );

      expect(state.toString(), isNot(contains('432')));
      expect(state.toString(), contains('filled: 3'));
    });
  });
}
