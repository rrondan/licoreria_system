import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/domain/entities/first_admin_draft.dart';
import 'package:licoreria_system/features/users/domain/usecases/prepare_first_admin_usecase.dart';
import 'package:licoreria_system/features/users/domain/usecases/start_session_usecase.dart';
import 'package:licoreria_system/features/users/presentation/bloc/create_admin_bloc.dart';
import 'package:licoreria_system/features/users/presentation/pages/create_admin_page.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/user_fixtures.dart';
import '../../../../support/users_mocks.dart';
import '../../../../support/widget_host.dart';

/// Steps 2 and 3 of the first-run setup at 1366×768 (ADR-0038).
void main() {
  late MockPrepareFirstAdminUseCase prepare;
  late MockCreateFirstAdminUseCase createFirstAdmin;
  late CurrentUser currentUser;
  late int timesBack;

  const draft = FirstAdminDraft(
    name: 'Rosa',
    pin: '1234',
    recoveryCode: 'ABCD-EFGH-2345',
  );

  setUp(() {
    prepare = MockPrepareFirstAdminUseCase();
    createFirstAdmin = MockCreateFirstAdminUseCase();
    currentUser = CurrentUser();
    timesBack = 0;
    addTearDown(currentUser.dispose);
  });

  Future<void> pumpPage(WidgetTester tester) async {
    final bloc = CreateAdminBloc(
      prepare,
      createFirstAdmin,
      StartSessionUseCase(currentUser),
    );
    addTearDown(bloc.close);
    await pumpHosted(
      tester,
      BlocProvider.value(
        value: bloc,
        child: CreateAdminPageBody(onBack: () => timesBack++),
      ),
    );
  }

  String step(String number) =>
      AppStrings.replace(AppStrings.setupStep, {'step': number});

  testWidgets(
    'BR-116: should show the recovery code once, and save her and enter only '
    'after she says she wrote it down',
    (tester) async {
      // Arrange
      when(
        () => prepare(const PrepareFirstAdminParams(name: 'Rosa', pin: '1234')),
      ).thenAnswer((_) async => const Success(draft));
      when(() => createFirstAdmin(draft))
          .thenAnswer((_) async => Success(buildUser()));
      await pumpPage(tester);
      expect(find.text(step('2')), findsOneWidget);

      // Act
      for (final (label, text) in [
        (UsersStrings.nameLabel, 'Rosa'),
        (UsersStrings.pinLabel, '1234'),
        (UsersStrings.pinConfirmationLabel, '1234'),
      ]) {
        await tester.enterText(find.widgetWithText(TextField, label), text);
      }
      await tester.tap(
        find.widgetWithText(FilledButton, UsersStrings.createAdminNext),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(step('3')), findsOneWidget);
      expect(find.text('ABCD-EFGH-2345'), findsOneWidget);
      expect(currentUser.isSignedIn, isFalse);
      verifyNever(() => createFirstAdmin(draft));

      await tester.tap(find.text(UsersStrings.recoveryCodeAcknowledged));
      await tester.pump();
      expect(currentUser.value, buildUser());
    },
  );

  testWidgets('F10: should go back to the store data', (tester) async {
    // Arrange
    await pumpPage(tester);

    // Act
    await tester.tap(find.text(AppStrings.back));

    // Assert
    expect(timesBack, 1);
  });
}
