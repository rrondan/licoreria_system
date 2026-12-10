import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/user_role.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/domain/usecases/create_assistant_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/user_fixtures.dart';
import '../../../../support/users_mocks.dart';

void main() {
  late MockUsersRepository repository;

  setUp(() => repository = MockUsersRepository());

  test('creates an assistant when the administrator asks', () async {
    // Arrange
    final assistant = buildUser(
      id: 'user-2',
      name: 'Luis',
      role: UserRole.assistant,
    );
    when(() => repository.createAssistant(name: 'Luis', pin: '5678'))
        .thenAnswer((_) async => Success(assistant));
    final useCase = CreateAssistantUseCase(repository, signedInAdmin());

    // Act
    final result = await useCase(
      const CreateAssistantParams(name: 'Luis ', pin: '5678'),
    );

    // Assert
    expect(result.dataOrNull, assistant);
  });

  test('BR-113: the assistant cannot add users', () async {
    // Arrange
    final useCase = CreateAssistantUseCase(repository, signedInAssistant());

    // Act
    final result = await useCase(
      const CreateAssistantParams(name: 'Otro', pin: '5678'),
    );

    // Assert
    expect(result.errorOrNull?.code, 'BR-113');
    verifyNever(
      () => repository.createAssistant(
        name: any(named: 'name'),
        pin: any(named: 'pin'),
      ),
    );
  });

  test('BR-111: rejects a PIN that is not four digits', () async {
    // Arrange
    final useCase = CreateAssistantUseCase(repository, signedInAdmin());

    // Act
    final result = await useCase(
      const CreateAssistantParams(name: 'Luis', pin: 'abcd'),
    );

    // Assert
    expect(result.errorOrNull?.code, 'BR-111');
  });

  test('S9: toString never shows the PIN', () {
    const params = CreateAssistantParams(name: 'Luis', pin: '4321');

    expect(params.toString(), isNot(contains('4321')));
  });
}
