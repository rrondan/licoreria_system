import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/domain/entities/admin_with_recovery_code.dart';
import 'package:licoreria_system/features/users/domain/usecases/create_first_admin_usecase.dart';
import 'package:licoreria_system/features/users/domain/usecases/start_session_usecase.dart';
import 'package:licoreria_system/features/users/presentation/bloc/create_admin_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/user_fixtures.dart';
import '../../../../support/users_mocks.dart';

void main() {
  late MockCreateFirstAdminUseCase createFirstAdmin;
  late CurrentUser currentUser;

  final issued = AdminWithRecoveryCode(
    admin: buildUser(),
    recoveryCode: 'ABCD-EFGH-2345',
  );

  setUpAll(() {
    registerFallbackValue(const CreateFirstAdminParams(name: '', pin: ''));
  });

  setUp(() {
    createFirstAdmin = MockCreateFirstAdminUseCase();
    currentUser = CurrentUser();
  });

  CreateAdminBloc build() =>
      CreateAdminBloc(createFirstAdmin, StartSessionUseCase(currentUser));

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
    verify: (_) => verifyNever(() => createFirstAdmin(any())),
  );

  blocTest<CreateAdminBloc, CreateAdminState>(
    'BR-116: shows the recovery code, and signs her in only once she has '
    'written it down',
    build: build,
    setUp: () => when(
      () => createFirstAdmin(
        const CreateFirstAdminParams(name: 'Rosa', pin: '1234'),
      ),
    ).thenAnswer((_) async => Success(issued)),
    act: (bloc) async {
      bloc.add(
        const CreateAdminEvent.submitted(
          name: 'Rosa',
          pin: '1234',
          pinConfirmation: '1234',
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(currentUser.isSignedIn, isFalse);
      bloc.add(const CreateAdminEvent.codeAcknowledged());
    },
    expect: () => [
      const CreateAdminState.form(isSaving: true),
      CreateAdminState.codeIssued(issued),
    ],
    verify: (_) => expect(currentUser.value, issued.admin),
  );

  blocTest<CreateAdminBloc, CreateAdminState>(
    'should show the refusal and keep the form',
    build: build,
    setUp: () => when(() => createFirstAdmin(any())).thenAnswer(
      (_) async => const Error(
        AppError.business(
          message: UsersStrings.usersAlreadyExist,
          code: 'INV-24',
          context: 'insertFirstAdmin',
        ),
      ),
    ),
    act: (bloc) => bloc.add(
      const CreateAdminEvent.submitted(
        name: 'Rosa',
        pin: '1234',
        pinConfirmation: '1234',
      ),
    ),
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
