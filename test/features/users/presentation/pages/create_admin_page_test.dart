import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/domain/entities/admin_with_recovery_code.dart';
import 'package:licoreria_system/features/users/domain/usecases/create_first_admin_usecase.dart';
import 'package:licoreria_system/features/users/domain/usecases/start_session_usecase.dart';
import 'package:licoreria_system/features/users/presentation/bloc/create_admin_bloc.dart';
import 'package:licoreria_system/features/users/presentation/pages/create_admin_page.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/user_fixtures.dart';
import '../../../../support/users_mocks.dart';
import '../../../../support/widget_host.dart';

/// "Crear administrador" at 1366×768 (ADR-0038).
void main() {
  late MockCreateFirstAdminUseCase createFirstAdmin;
  late CurrentUser currentUser;

  final issued = AdminWithRecoveryCode(
    admin: buildUser(),
    recoveryCode: 'ABCD-EFGH-2345',
  );

  setUp(() {
    createFirstAdmin = MockCreateFirstAdminUseCase();
    currentUser = CurrentUser();
    addTearDown(currentUser.dispose);
  });

  testWidgets(
    'BR-116: should show the recovery code once, and enter only after she '
    'says she wrote it down',
    (tester) async {
      // Arrange
      when(
        () => createFirstAdmin(
          const CreateFirstAdminParams(name: 'Rosa', pin: '1234'),
        ),
      ).thenAnswer((_) async => Success(issued));
      final bloc = CreateAdminBloc(
        createFirstAdmin,
        StartSessionUseCase(currentUser),
      );
      addTearDown(bloc.close);
      await pumpHosted(
        tester,
        BlocProvider.value(value: bloc, child: const CreateAdminPageBody()),
      );

      // Act
      await tester.enterText(
        find.widgetWithText(TextField, UsersStrings.nameLabel),
        'Rosa',
      );
      await tester.enterText(
        find.widgetWithText(TextField, UsersStrings.pinLabel),
        '1234',
      );
      await tester.enterText(
        find.widgetWithText(TextField, UsersStrings.pinConfirmationLabel),
        '1234',
      );
      await tester.tap(
        find.widgetWithText(FilledButton, UsersStrings.createAdmin),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('ABCD-EFGH-2345'), findsOneWidget);
      expect(currentUser.isSignedIn, isFalse);

      await tester.tap(find.text(UsersStrings.recoveryCodeAcknowledged));
      await tester.pumpAndSettle();
      expect(currentUser.value, issued.admin);
    },
  );
}
