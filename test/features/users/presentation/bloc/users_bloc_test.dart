import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/user.dart';
import 'package:licoreria_system/core/auth/user_role.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/domain/usecases/change_pin_usecase.dart';
import 'package:licoreria_system/features/users/domain/usecases/create_assistant_usecase.dart';
import 'package:licoreria_system/features/users/domain/usecases/set_user_active_usecase.dart';
import 'package:licoreria_system/features/users/presentation/bloc/users_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/user_fixtures.dart';
import '../../../../support/users_mocks.dart';

void main() {
  late MockUsersRepository repository;
  late MockCreateAssistantUseCase createAssistant;
  late MockChangePinUseCase changePin;
  late MockSetUserActiveUseCase setUserActive;

  final admin = buildUser();
  final assistant = buildUser(
    id: 'user-assistant',
    name: 'Luis',
    role: UserRole.assistant,
  );

  setUp(() {
    repository = MockUsersRepository();
    createAssistant = MockCreateAssistantUseCase();
    changePin = MockChangePinUseCase();
    setUserActive = MockSetUserActiveUseCase();
  });

  UsersBloc build() =>
      UsersBloc(repository, createAssistant, changePin, setUserActive);

  blocTest<UsersBloc, UsersState>(
    'should list every user the stream brings',
    build: build,
    setUp: () =>
        when(() => repository.watchUsers())
            .thenAnswer((_) => Stream.value([admin, assistant])),
    act: (bloc) => bloc.add(const UsersEvent.opened()),
    expect: () => [
      UsersState.ready(users: [admin, assistant]),
    ],
  );

  blocTest<UsersBloc, UsersState>(
    'should confirm a new assistant; the list itself comes from the stream',
    build: build,
    setUp: () => when(
      () => createAssistant(
        const CreateAssistantParams(name: 'Luis', pin: '5678'),
      ),
    ).thenAnswer((_) async => Success(assistant)),
    seed: () => UsersState.ready(users: [admin]),
    act: (bloc) =>
        bloc.add(const UsersEvent.assistantAdded(name: 'Luis', pin: '5678')),
    expect: () => [
      UsersState.ready(users: [admin], notice: UsersStrings.assistantAdded),
    ],
  );

  blocTest<UsersBloc, UsersState>(
    'should confirm a changed PIN',
    build: build,
    setUp: () => when(
      () => changePin(
        const ChangePinParams(userId: 'user-assistant', pin: '0000'),
      ),
    ).thenAnswer((_) async => const Success(null)),
    seed: () => UsersState.ready(users: [admin, assistant]),
    act: (bloc) => bloc.add(
      const UsersEvent.pinChanged(userId: 'user-assistant', pin: '0000'),
    ),
    expect: () => [
      UsersState.ready(
        users: [admin, assistant],
        notice: UsersStrings.pinChanged,
      ),
    ],
  );

  blocTest<UsersBloc, UsersState>(
    'INV-24: shows the refusal to deactivate the last administrator and keeps '
    'the list',
    build: build,
    setUp: () =>
        when(
          () => setUserActive(
            const SetUserActiveParams(userId: 'user-admin', isActive: false),
          ),
        ).thenAnswer(
          (_) async => const Error(
            AppError.business(
              message: UsersStrings.lastActiveAdmin,
              code: 'INV-24',
              context: 'setActive',
            ),
          ),
        ),
    seed: () => UsersState.ready(users: [admin, assistant]),
    act: (bloc) => bloc.add(
      const UsersEvent.activeToggled(userId: 'user-admin', isActive: false),
    ),
    expect: () => [
      UsersState.ready(
        users: [admin, assistant],
        errorMessage: UsersStrings.lastActiveAdmin,
      ),
    ],
  );

  test('should stop listening when closed', () async {
    // Arrange
    final controller = StreamController<List<User>>();
    when(() => repository.watchUsers()).thenAnswer((_) => controller.stream);
    final bloc = build()..add(const UsersEvent.opened());
    await Future<void>.delayed(Duration.zero);

    // Act
    await bloc.close();

    // Assert
    expect(controller.hasListener, isFalse);
    await controller.close();
  });

  test('S9: PIN events never show a PIN', () {
    const added = UsersEvent.assistantAdded(name: 'Luis', pin: '4321');
    const changed = UsersEvent.pinChanged(
      userId: 'user-admin',
      pin: '4321',
      currentPin: '1234',
    );

    expect(added.toString(), isNot(contains('4321')));
    expect(changed.toString(), isNot(contains('4321')));
    expect(changed.toString(), isNot(contains('1234')));
  });
}
