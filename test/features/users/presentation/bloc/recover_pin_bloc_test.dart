import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/domain/entities/admin_with_recovery_code.dart';
import 'package:licoreria_system/features/users/domain/usecases/recover_admin_pin_usecase.dart';
import 'package:licoreria_system/features/users/domain/usecases/start_session_usecase.dart';
import 'package:licoreria_system/features/users/presentation/bloc/recover_pin_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/user_fixtures.dart';
import '../../../../support/users_mocks.dart';

void main() {
  late MockRecoverAdminPinUseCase recover;
  late CurrentUser currentUser;

  final issued = AdminWithRecoveryCode(
    admin: buildUser(),
    recoveryCode: 'WXYZ-2345-ABCD',
  );

  setUpAll(() {
    registerFallbackValue(
      const RecoverAdminPinParams(recoveryCode: '', newPin: ''),
    );
  });

  setUp(() {
    recover = MockRecoverAdminPinUseCase();
    currentUser = CurrentUser();
  });

  RecoverPinBloc build() =>
      RecoverPinBloc(recover, StartSessionUseCase(currentUser));

  blocTest<RecoverPinBloc, RecoverPinState>(
    'BR-116: sets the new PIN, shows the new code, then signs her in',
    build: build,
    setUp: () => when(
      () => recover(
        const RecoverAdminPinParams(
          recoveryCode: 'RECU-PERA-2345',
          newPin: '4321',
        ),
      ),
    ).thenAnswer((_) async => Success(issued)),
    act: (bloc) async {
      bloc.add(
        const RecoverPinEvent.submitted(
          recoveryCode: 'RECU-PERA-2345',
          newPin: '4321',
          pinConfirmation: '4321',
        ),
      );
      await Future<void>.delayed(Duration.zero);
      bloc.add(const RecoverPinEvent.codeAcknowledged());
    },
    expect: () => [
      const RecoverPinState.form(isSaving: true),
      RecoverPinState.codeIssued(issued),
    ],
    verify: (_) => expect(currentUser.value, issued.admin),
  );

  blocTest<RecoverPinBloc, RecoverPinState>(
    'should refuse two different PINs',
    build: build,
    act: (bloc) => bloc.add(
      const RecoverPinEvent.submitted(
        recoveryCode: 'RECU-PERA-2345',
        newPin: '4321',
        pinConfirmation: '1234',
      ),
    ),
    expect: () => [
      const RecoverPinState.form(
        errorMessage: UsersStrings.validationPinMismatch,
      ),
    ],
  );

  blocTest<RecoverPinBloc, RecoverPinState>(
    'should say a wrong code is wrong and keep the form',
    build: build,
    setUp: () => when(() => recover(any())).thenAnswer(
      (_) async => const Error(
        AppError.business(
          message: UsersStrings.wrongRecoveryCode,
          code: 'BR-116',
          context: 'recoverAdminPin',
        ),
      ),
    ),
    act: (bloc) => bloc.add(
      const RecoverPinEvent.submitted(
        recoveryCode: 'NOPE-NOPE-NOPE',
        newPin: '4321',
        pinConfirmation: '4321',
      ),
    ),
    expect: () => [
      const RecoverPinState.form(isSaving: true),
      const RecoverPinState.form(errorMessage: UsersStrings.wrongRecoveryCode),
    ],
    verify: (_) => expect(currentUser.isSignedIn, isFalse),
  );

  test('S9: the submitted event never shows the code or the PIN', () {
    const event = RecoverPinEvent.submitted(
      recoveryCode: 'RECU-PERA-2345',
      newPin: '4321',
      pinConfirmation: '4321',
    );

    expect(event.toString(), isNot(contains('RECU')));
    expect(event.toString(), isNot(contains('4321')));
  });
}
