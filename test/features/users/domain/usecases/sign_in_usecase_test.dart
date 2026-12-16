import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/domain/usecases/sign_in_usecase.dart';
import 'package:licoreria_system/features/users/domain/usecases/start_session_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/user_fixtures.dart';
import '../../../../support/users_mocks.dart';

void main() {
  late MockUsersRepository repository;
  late CurrentUser currentUser;
  late SignInUseCase useCase;

  setUp(() {
    repository = MockUsersRepository();
    currentUser = CurrentUser();
    useCase = SignInUseCase(repository, StartSessionUseCase(currentUser));
  });

  test('BR-111: signs in the user whose PIN it is', () async {
    // Arrange
    final user = buildUser();
    when(() => repository.verifyPin(userId: 'user-admin', pin: '1234'))
        .thenAnswer((_) async => Success(user));

    // Act
    final result = await useCase(
      const SignInParams(userId: 'user-admin', pin: '1234'),
    );

    // Assert
    expect(result.dataOrNull, user);
    expect(currentUser.value, user);
  });

  test('BR-111: a wrong PIN signs nobody in', () async {
    // Arrange
    when(() => repository.verifyPin(userId: 'user-admin', pin: '9999'))
        .thenAnswer(
          (_) async => const Error(
            AppError.business(
              message: AppStrings.wrongPin,
              code: 'BR-111',
              context: 'verifyPin',
            ),
          ),
        );

    // Act
    final result = await useCase(
      const SignInParams(userId: 'user-admin', pin: '9999'),
    );

    // Assert
    expect(result.errorOrNull?.message, AppStrings.wrongPin);
    expect(currentUser.isSignedIn, isFalse);
  });

  test(
    'BR-111: rejects a PIN that is not four digits without hashing it',
    () async {
      // Act
      final result = await useCase(
        const SignInParams(userId: 'user-admin', pin: '12a'),
      );

      // Assert
      expect(result.errorOrNull?.message, UsersStrings.validationPinFormat);
      verifyNever(
        () => repository.verifyPin(
          userId: any(named: 'userId'),
          pin: any(named: 'pin'),
        ),
      );
    },
  );

  test('S9: toString never shows the PIN', () {
    const params = SignInParams(userId: 'user-admin', pin: '4321');

    expect(params.toString(), isNot(contains('4321')));
    expect(params.toString(), contains('user-admin'));
  });
}
