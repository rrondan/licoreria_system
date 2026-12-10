import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/user_role.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/domain/usecases/create_assistant_usecase.dart';
import 'package:licoreria_system/features/users/domain/usecases/set_user_active_usecase.dart';
import 'package:licoreria_system/features/users/presentation/bloc/users_bloc.dart';
import 'package:licoreria_system/features/users/presentation/pages/users_page.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/user_fixtures.dart';
import '../../../../support/users_mocks.dart';
import '../../../../support/widget_host.dart';

/// The administrator's users at 1366×768 (ADR-0038).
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

  setUpAll(() {
    registerFallbackValue(const CreateAssistantParams(name: '', pin: ''));
  });

  setUp(() {
    repository = MockUsersRepository();
    createAssistant = MockCreateAssistantUseCase();
    changePin = MockChangePinUseCase();
    setUserActive = MockSetUserActiveUseCase();
    when(() => repository.watchUsers())
        .thenAnswer((_) => Stream.value([admin, assistant]));
  });

  Future<void> pumpUsers(WidgetTester tester) async {
    final bloc = UsersBloc(
      repository,
      createAssistant,
      changePin,
      setUserActive,
    )..add(const UsersEvent.opened());
    addTearDown(bloc.close);
    await pumpHosted(
      tester,
      BlocProvider.value(
        value: bloc,
        child: const UsersPageBody(currentUserId: 'user-admin'),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder inRow(String id, Finder finder) =>
      find.descendant(of: find.byKey(ValueKey(id)), matching: finder);

  testWidgets('BR-113: should not offer to deactivate her own user', (
    tester,
  ) async {
    // Arrange & Act
    await pumpUsers(tester);

    // Assert
    expect(inRow('user-admin', find.text('Rosa (tú)')), findsOneWidget);
    expect(
      inRow('user-admin', find.text(UsersStrings.deactivate)),
      findsNothing,
    );
    expect(
      inRow('user-assistant', find.text(UsersStrings.deactivate)),
      findsOneWidget,
    );
  });

  testWidgets('should deactivate the assistant', (tester) async {
    // Arrange
    when(
      () => setUserActive(
        const SetUserActiveParams(userId: 'user-assistant', isActive: false),
      ),
    ).thenAnswer((_) async => const Success(null));
    await pumpUsers(tester);

    // Act
    await tester.tap(
      inRow('user-assistant', find.text(UsersStrings.deactivate)),
    );
    await tester.pumpAndSettle();

    // Assert
    verify(
      () => setUserActive(
        const SetUserActiveParams(userId: 'user-assistant', isActive: false),
      ),
    ).called(1);
  });

  testWidgets('should add an assistant from the dialog', (tester) async {
    // Arrange
    when(
      () => createAssistant(
        const CreateAssistantParams(name: 'Ana', pin: '4321'),
      ),
    ).thenAnswer((_) async => Success(assistant));
    await pumpUsers(tester);

    // Act
    await tester.tap(find.text(UsersStrings.addAssistant));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, UsersStrings.nameLabel),
      'Ana',
    );
    await tester.enterText(
      find.widgetWithText(TextField, UsersStrings.pinLabel),
      '4321',
    );
    await tester.enterText(
      find.widgetWithText(TextField, UsersStrings.pinConfirmationLabel),
      '4321',
    );
    await tester.tap(find.text(UsersStrings.save));
    await tester.pumpAndSettle();

    // Assert
    verify(
      () => createAssistant(
        const CreateAssistantParams(name: 'Ana', pin: '4321'),
      ),
    ).called(1);
    expect(find.text(UsersStrings.assistantAdded), findsOneWidget);
  });

  testWidgets('should keep the dialog open when the two PINs differ', (
    tester,
  ) async {
    // Arrange
    await pumpUsers(tester);
    await tester.tap(find.text(UsersStrings.addAssistant));
    await tester.pumpAndSettle();

    // Act
    await tester.enterText(
      find.widgetWithText(TextField, UsersStrings.nameLabel),
      'Ana',
    );
    await tester.enterText(
      find.widgetWithText(TextField, UsersStrings.pinLabel),
      '4321',
    );
    await tester.enterText(
      find.widgetWithText(TextField, UsersStrings.pinConfirmationLabel),
      '4322',
    );
    await tester.tap(find.text(UsersStrings.save));
    await tester.pumpAndSettle();

    // Assert
    expect(find.text(UsersStrings.validationPinMismatch), findsOneWidget);
    verifyNever(() => createAssistant(any()));
  });
}
