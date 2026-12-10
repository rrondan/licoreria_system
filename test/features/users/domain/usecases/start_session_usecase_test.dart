import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/domain/usecases/start_session_usecase.dart';

import '../../../../support/user_fixtures.dart';

/// PR #5 review S5: the single way into [CurrentUser].
void main() {
  late CurrentUser currentUser;
  late StartSessionUseCase useCase;

  setUp(() {
    currentUser = CurrentUser();
    useCase = StartSessionUseCase(currentUser);
  });

  test('should sign the user in and return her', () async {
    // Arrange
    final user = buildUser();

    // Act
    final result = await useCase(user);

    // Assert
    expect(result.dataOrNull, user);
    expect(currentUser.value, user);
  });

  test('BR-111: should refuse an inactive user and sign nobody in', () async {
    // Act
    final result = await useCase(buildUser(isActive: false));

    // Assert
    expect(result.errorOrNull?.message, UsersStrings.userInactive);
    expect(result.errorOrNull?.code, 'BR-111');
    expect(currentUser.isSignedIn, isFalse);
  });
}
