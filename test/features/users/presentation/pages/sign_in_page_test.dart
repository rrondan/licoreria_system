import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/user.dart';
import 'package:licoreria_system/core/auth/user_role.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/domain/usecases/sign_in_usecase.dart';
import 'package:licoreria_system/features/users/presentation/bloc/sign_in_bloc.dart';
import 'package:licoreria_system/features/users/presentation/pages/sign_in_page.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/user_fixtures.dart';
import '../../../../support/users_mocks.dart';
import '../../../../support/widget_host.dart';

/// "¿Quién atiende?" at 1366×768 (ADR-0038).
///
/// Tested at widget level because a mistake here is not cosmetic: a PIN pad
/// that skips a digit, or a "forgot PIN" offered to the assistant, is a way in
/// or a way locked out.
void main() {
  late MockUsersRepository repository;
  late MockSignInUseCase signIn;

  final admin = buildUser();
  final assistant = buildUser(
    id: 'user-assistant',
    name: 'Luis',
    role: UserRole.assistant,
  );

  setUpAll(() {
    registerFallbackValue(const SignInParams(userId: '', pin: ''));
  });

  setUp(() {
    repository = MockUsersRepository();
    signIn = MockSignInUseCase();
  });

  Future<void> pumpSignIn(WidgetTester tester, List<User> users) async {
    when(() => repository.watchUsers()).thenAnswer((_) => Stream.value(users));
    final bloc = SignInBloc(repository, signIn)
      ..add(const SignInEvent.opened());
    addTearDown(bloc.close);
    await pumpHosted(
      tester,
      BlocProvider.value(value: bloc, child: const SignInPageBody()),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'BR-111: should list the users, then ask the picked one for a PIN',
    (tester) async {
      // Arrange
      await pumpSignIn(tester, [admin, assistant]);
      expect(find.text(UsersStrings.signInTitle), findsOneWidget);

      // Act
      await tester.tap(find.text('Luis'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('PIN de Luis'), findsOneWidget);
      expect(find.text(UsersStrings.chooseAnotherUser), findsOneWidget);
    },
  );

  testWidgets('BR-116: should offer "forgot PIN" to the administrator only', (
    tester,
  ) async {
    // Arrange
    await pumpSignIn(tester, [admin, assistant]);

    // Act
    await tester.tap(find.text('Luis'));
    await tester.pumpAndSettle();
    final forAssistant = find.text(UsersStrings.forgotPin).evaluate().length;
    await tester.tap(find.text(UsersStrings.chooseAnotherUser));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rosa'));
    await tester.pumpAndSettle();

    // Assert
    expect(forAssistant, 0);
    expect(find.text(UsersStrings.forgotPin), findsOneWidget);
  });

  testWidgets('should not offer another user when there is only one', (
    tester,
  ) async {
    // Arrange & Act
    await pumpSignIn(tester, [admin]);

    // Assert
    expect(find.text('PIN de Rosa'), findsOneWidget);
    expect(find.text(UsersStrings.chooseAnotherUser), findsNothing);
  });

  testWidgets('should take the PIN from the pad and say when it is wrong', (
    tester,
  ) async {
    // Arrange
    when(() => signIn(any())).thenAnswer(
      (_) async => const Error(
        AppError.business(
          message: AppStrings.wrongPin,
          code: 'BR-111',
          context: 'verifyPin',
        ),
      ),
    );
    await pumpSignIn(tester, [admin]);

    // Act
    for (final digit in ['1', '2', '3', '9']) {
      await tester.tap(find.text(digit));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    // Assert
    verify(() => signIn(const SignInParams(userId: 'user-admin', pin: '1239')))
        .called(1);
    expect(find.text(AppStrings.wrongPin), findsOneWidget);
  });

  testWidgets('should take the PIN from the keyboard, with Backspace', (
    tester,
  ) async {
    // Arrange
    when(() => signIn(any())).thenAnswer((_) async => Success(admin));
    await pumpSignIn(tester, [admin]);

    // Act
    // The counter PC has a keyboard; a mouse on a pad is slow.
    for (final key in [
      LogicalKeyboardKey.digit1,
      LogicalKeyboardKey.digit9,
      LogicalKeyboardKey.backspace,
      LogicalKeyboardKey.digit2,
      LogicalKeyboardKey.digit3,
      LogicalKeyboardKey.digit4,
    ]) {
      await tester.sendKeyEvent(key);
      await tester.pump();
    }
    await tester.pumpAndSettle();

    // Assert
    verify(() => signIn(const SignInParams(userId: 'user-admin', pin: '1234')))
        .called(1);
  });
}
