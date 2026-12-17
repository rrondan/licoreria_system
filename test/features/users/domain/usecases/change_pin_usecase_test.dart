import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/user_role.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/domain/usecases/change_pin_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/user_fixtures.dart';
import '../../../../support/users_mocks.dart';

void main() {
  late MockUsersRepository repository;

  final admin = buildUser();
  final assistant = buildUser(
    id: 'user-assistant',
    name: 'Luis',
    role: UserRole.assistant,
  );

  setUp(() {
    repository = MockUsersRepository();
    when(() => repository.findUser('user-admin'))
        .thenAnswer((_) async => Success(admin));
    when(() => repository.findUser('user-assistant'))
        .thenAnswer((_) async => Success(assistant));
    when(
      () => repository.changePin(
        userId: any(named: 'userId'),
        pin: any(named: 'pin'),
      ),
    ).thenAnswer((_) async => const Success(null));
  });

  ChangePinUseCase build() => ChangePinUseCase(repository, signedInAdmin());

  test(
    "the administrator sets an assistant's PIN with no current PIN",
    () async {
      // Act
      final result = await build()(
        const ChangePinParams(userId: 'user-assistant', pin: '0000'),
      );

      // Assert
      expect(result, isA<Success<void, AppError>>());
      verify(() => repository.changePin(userId: 'user-assistant', pin: '0000'))
          .called(1);
      verifyNever(
        () => repository.verifyPin(
          userId: any(named: 'userId'),
          pin: any(named: 'pin'),
        ),
      );
    },
  );

  test('BR-113: an assistant cannot change any PIN', () async {
    // Act
    final result = await ChangePinUseCase(repository, signedInAssistant())(
      const ChangePinParams(userId: 'user-assistant', pin: '0000'),
    );

    // Assert
    expect(result.errorOrNull?.code, 'BR-113');
    verifyNever(
      () => repository.changePin(
        userId: any(named: 'userId'),
        pin: any(named: 'pin'),
      ),
    );
  });

  test('BR-111: rejects a PIN that is not four digits', () async {
    // Act
    final result = await build()(
      const ChangePinParams(
        userId: 'user-admin',
        pin: '123',
        currentPin: '1234',
      ),
    );

    // Assert
    expect(result.errorOrNull?.message, UsersStrings.validationPinFormat);
  });

  group("BR-118 — an administrator's PIN asks for her current one", () {
    test('should refuse without the current PIN', () async {
      // Act
      final result = await build()(
        const ChangePinParams(userId: 'user-admin', pin: '4321'),
      );

      // Assert
      expect(result.errorOrNull?.code, 'BR-118');
      expect(result.errorOrNull?.message, UsersStrings.currentPinRequired);
      verifyNever(
        () => repository.changePin(
          userId: any(named: 'userId'),
          pin: any(named: 'pin'),
        ),
      );
    });

    test('should refuse a wrong current PIN, as the repository says', () async {
      // Arrange
      when(() => repository.verifyPin(userId: 'user-admin', pin: '9999'))
          .thenAnswer(
            (_) async => const Error(
              AppError.business(
                message: AppStrings.wrongPin,
                code: 'BR-111',
                context: 'checkPin',
              ),
            ),
          );

      // Act
      final result = await build()(
        const ChangePinParams(
          userId: 'user-admin',
          pin: '4321',
          currentPin: '9999',
        ),
      );

      // Assert
      // The repository's verification is BR-117's counter too: a wrong current
      // PIN here counts like one at sign-in.
      expect(result.errorOrNull?.message, AppStrings.wrongPin);
      verifyNever(
        () => repository.changePin(
          userId: any(named: 'userId'),
          pin: any(named: 'pin'),
        ),
      );
    });

    test('should change it with the right current PIN', () async {
      // Arrange
      when(() => repository.verifyPin(userId: 'user-admin', pin: '1234'))
          .thenAnswer((_) async => Success(admin));

      // Act
      final result = await build()(
        const ChangePinParams(
          userId: 'user-admin',
          pin: '4321',
          currentPin: '1234',
        ),
      );

      // Assert
      expect(result, isA<Success<void, AppError>>());
      verify(() => repository.changePin(userId: 'user-admin', pin: '4321'))
          .called(1);
    });
  });

  test('S9: toString never shows a PIN', () {
    const params = ChangePinParams(
      userId: 'user-admin',
      pin: '4321',
      currentPin: '1234',
    );

    expect(params.toString(), isNot(contains('4321')));
    expect(params.toString(), isNot(contains('1234')));
  });
}
