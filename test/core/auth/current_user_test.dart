import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/permission.dart';
import 'package:licoreria_system/core/auth/user_role.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';

import '../../support/user_fixtures.dart';

void main() {
  late CurrentUser currentUser;

  setUp(() => currentUser = CurrentUser());
  tearDown(() => currentUser.dispose());

  test('should start with nobody signed in, who may do nothing', () {
    expect(currentUser.value, isNull);
    expect(currentUser.isSignedIn, isFalse);
    for (final permission in Permission.values) {
      expect(currentUser.can(permission), isFalse);
    }
  });

  test('BR-111: should announce every sign-in and sign-out', () async {
    // Arrange
    final admin = buildUser();
    final changes = <Object?>[];
    final subscription = currentUser.changes.listen(changes.add);

    // Act
    currentUser
      ..signIn(admin)
      ..signOut();
    await Future<void>.delayed(Duration.zero);

    // Assert
    expect(changes, [admin, null]);
    expect(currentUser.value, isNull);
    await subscription.cancel();
  });

  test(
    'BR-113: should deny the assistant with an error the screen can show',
    () {
      // Arrange
      currentUser.signIn(buildUser(role: UserRole.assistant));

      // Act
      final denied = currentUser.deny(Permission.editCatalog, context: 'test');

      // Assert
      expect(denied?.message, AppStrings.needsAdministrator);
      expect(denied?.code, 'BR-113');
    },
  );

  test('should allow the administrator', () {
    // Arrange
    currentUser.signIn(buildUser());

    // Act & Assert
    expect(currentUser.deny(Permission.manageUsers, context: 'test'), isNull);
  });
}
