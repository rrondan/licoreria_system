import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/domain/usecases/set_user_active_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/user_fixtures.dart';
import '../../../../support/users_mocks.dart';

void main() {
  late MockUsersRepository repository;

  setUp(() => repository = MockUsersRepository());

  test('the administrator deactivates an assistant', () async {
    // Arrange
    when(
      () => repository.setUserActive(userId: 'user-assistant', isActive: false),
    ).thenAnswer((_) async => const Success(null));
    final useCase = SetUserActiveUseCase(repository, signedInAdmin());

    // Act
    final result = await useCase(
      const SetUserActiveParams(userId: 'user-assistant', isActive: false),
    );

    // Assert
    expect(result.errorOrNull, isNull);
    verify(
      () => repository.setUserActive(userId: 'user-assistant', isActive: false),
    ).called(1);
  });

  test('nobody deactivates themselves', () async {
    // Arrange
    final useCase = SetUserActiveUseCase(repository, signedInAdmin());

    // Act
    final result = await useCase(
      const SetUserActiveParams(userId: 'user-admin', isActive: false),
    );

    // Assert
    expect(result.errorOrNull?.message, UsersStrings.cannotDeactivateYourself);
    verifyNever(
      () => repository.setUserActive(
        userId: any(named: 'userId'),
        isActive: any(named: 'isActive'),
      ),
    );
  });

  test('BR-113: the assistant cannot deactivate anyone', () async {
    // Arrange
    final useCase = SetUserActiveUseCase(repository, signedInAssistant());

    // Act
    final result = await useCase(
      const SetUserActiveParams(userId: 'user-admin', isActive: false),
    );

    // Assert
    expect(result.errorOrNull?.code, 'BR-113');
  });
}
