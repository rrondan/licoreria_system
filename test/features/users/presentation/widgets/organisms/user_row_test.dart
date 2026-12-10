import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/user_role.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/presentation/widgets/organisms.dart';

import '../../../../../support/user_fixtures.dart';
import '../../../../../support/widget_host.dart';

void main() {
  final assistant = buildUser(
    id: 'user-assistant',
    name: 'Luis',
    role: UserRole.assistant,
  );

  testWidgets('should hide the deactivate button when it may not be used', (
    tester,
  ) async {
    await pumpHosted(
      tester,
      UserRow(
        user: buildUser(),
        isSelf: false,
        canDeactivate: false,
        onChangePin: () {},
        onActiveToggled: (_) {},
      ),
    );

    expect(find.text(UsersStrings.deactivate), findsNothing);
    expect(find.text(UsersStrings.changePin), findsOneWidget);
  });

  testWidgets('should ask to deactivate an active user', (tester) async {
    // Arrange
    bool? toggled;
    await pumpHosted(
      tester,
      UserRow(
        user: assistant,
        isSelf: false,
        canDeactivate: true,
        onChangePin: () {},
        onActiveToggled: (isActive) => toggled = isActive,
      ),
    );

    // Act
    await tester.tap(find.text(UsersStrings.deactivate));

    // Assert
    expect(toggled, isFalse);
  });

  testWidgets('should mark an inactive user and offer to reactivate her', (
    tester,
  ) async {
    // Arrange
    bool? toggled;
    await pumpHosted(
      tester,
      UserRow(
        user: assistant.copyWith(isActive: false),
        isSelf: false,
        canDeactivate: true,
        onChangePin: () {},
        onActiveToggled: (isActive) => toggled = isActive,
      ),
    );

    // Act
    await tester.tap(find.text(UsersStrings.reactivate));

    // Assert
    expect(find.textContaining(UsersStrings.inactive), findsOneWidget);
    expect(toggled, isTrue);
  });

  testWidgets('should mark her own row', (tester) async {
    await pumpHosted(
      tester,
      UserRow(
        user: buildUser(),
        isSelf: true,
        canDeactivate: false,
        onChangePin: () {},
        onActiveToggled: (_) {},
      ),
    );

    expect(find.text('Rosa ${UsersStrings.you}'), findsOneWidget);
  });
}
