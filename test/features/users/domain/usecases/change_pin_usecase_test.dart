import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/domain/usecases/change_pin_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/user_fixtures.dart';
import '../../../../support/users_mocks.dart';

void main() {
  late MockUsersRepository repository;

  setUp(() => repository = MockUsersRepository());

  test('the administrator changes anyone\'s PIN', () async {
    // Arrange
    when(
      () => repository.changePin(userId: 'user-assistant', pin: '0000'),
    ).thenAnswer((_) async => const Success(null));
    final useCase = ChangePinUseCase(repository, signedInAdmin());

    // Act
    final result = await useCase(
      const ChangePinParams(userId: 'user-assistant', pin: '0000'),
    );

    // Assert
    expect(result.errorOrNull, isNull);
    verify(
      () => repository.changePin(userId: 'user-assistant', pin: '0000'),
    ).called(1);
  });

  test('BR-113: the assistant cannot change PINs, not even their own',
      () async {
    // Arrange
    final useCase = ChangePinUseCase(repository, signedInAssistant());

    // Act
    final result = await useCase(
      const ChangePinParams(userId: 'user-assistant', pin: '0000'),
    );

    // Assert
    expect(result.errorOrNull?.code, 'BR-113');
  });

  test('BR-111: rejects a PIN that is not four digits', () async {
    // Arrange
    final useCase = ChangePinUseCase(repository, signedInAdmin());

    // Act
    final result = await useCase(
      const ChangePinParams(userId: 'user-admin', pin: '123'),
    );

    // Assert
    expect(result.errorOrNull?.code, 'BR-111');
  });
}
