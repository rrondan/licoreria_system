import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/domain/entities/admin_with_recovery_code.dart';
import 'package:licoreria_system/features/users/domain/usecases/recover_admin_pin_usecase.dart';
import 'package:licoreria_system/features/users/domain/usecases/start_session_usecase.dart';
import 'package:licoreria_system/features/users/presentation/bloc/recover_pin_bloc.dart';
import 'package:licoreria_system/features/users/presentation/pages/recover_pin_page.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/user_fixtures.dart';
import '../../../../support/users_mocks.dart';
import '../../../../support/widget_host.dart';

/// "Recuperar PIN de administrador" at 1366×768 (ADR-0038) — BR-116.
void main() {
  late MockRecoverAdminPinUseCase recover;
  late CurrentUser currentUser;

  const params = RecoverAdminPinParams(
    recoveryCode: 'RECU-PERA-2345',
    newPin: '4321',
  );
  final issued = AdminWithRecoveryCode(
    admin: buildUser(),
    recoveryCode: 'NUEV-OCOD-6789',
  );

  setUp(() {
    recover = MockRecoverAdminPinUseCase();
    currentUser = CurrentUser();
    addTearDown(currentUser.dispose);
  });

  Future<void> pumpRecover(WidgetTester tester) async {
    final bloc = RecoverPinBloc(recover, StartSessionUseCase(currentUser));
    addTearDown(bloc.close);
    await pumpHosted(
      tester,
      BlocProvider.value(value: bloc, child: const RecoverPinPageBody()),
    );
  }

  Future<void> fillIn(
    WidgetTester tester, {
    String code = 'recupera2345',
    String pin = '4321',
    String confirmation = '4321',
  }) async {
    await tester.enterText(
      find.widgetWithText(TextField, UsersStrings.recoveryCodeLabel),
      code,
    );
    await tester.enterText(
      find.widgetWithText(TextField, UsersStrings.newPinLabel),
      pin,
    );
    await tester.enterText(
      find.widgetWithText(TextField, UsersStrings.pinConfirmationLabel),
      confirmation,
    );
    await tester.tap(find.text(UsersStrings.recover));
    await tester.pumpAndSettle();
  }

  testWidgets('should show the new code once, and enter only after she says '
      'she wrote it down', (tester) async {
    // Arrange
    when(() => recover(params)).thenAnswer((_) async => Success(issued));
    await pumpRecover(tester);

    // Act
    await fillIn(tester);

    // Assert — the code she typed is grouped as on paper before it is sent.
    verify(() => recover(params)).called(1);
    expect(find.text('NUEV-OCOD-6789'), findsOneWidget);
    expect(currentUser.isSignedIn, isFalse);

    await tester.tap(find.text(UsersStrings.recoveryCodeAcknowledged));
    await tester.pumpAndSettle();
    expect(currentUser.value, issued.admin);
  });

  testWidgets('should keep her on the form with the reason when the code is '
      'wrong', (tester) async {
    // Arrange
    when(() => recover(params)).thenAnswer(
      (_) async => const Error(
        AppError.business(
          message: UsersStrings.wrongRecoveryCode,
          code: 'BR-116',
          context: 'recoverAdminPin',
        ),
      ),
    );
    await pumpRecover(tester);

    // Act
    await fillIn(tester);

    // Assert
    expect(find.text(UsersStrings.wrongRecoveryCode), findsOneWidget);
    expect(find.text(UsersStrings.recover), findsOneWidget);
    expect(currentUser.isSignedIn, isFalse);
  });

  testWidgets('should not send anything when the two PINs differ', (
    tester,
  ) async {
    // Arrange
    await pumpRecover(tester);

    // Act
    await fillIn(tester, confirmation: '4322');

    // Assert
    expect(find.text(UsersStrings.validationPinMismatch), findsOneWidget);
    verifyNever(() => recover(params));
  });
}
