import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/domain/entities/first_admin_draft.dart';
import 'package:licoreria_system/features/users/domain/usecases/create_first_admin_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/user_fixtures.dart';
import '../../../../support/users_mocks.dart';

void main() {
  late MockUsersRepository repository;
  late CreateFirstAdminUseCase useCase;

  const draft = FirstAdminDraft(
    name: 'Rosa',
    pin: '1234',
    recoveryCode: 'ABCD-EFGH-2345',
  );

  setUp(() {
    repository = MockUsersRepository();
    useCase = CreateFirstAdminUseCase(repository);
  });

  test('BR-116: creates the administrator with the code she wrote down, '
      'without its dashes', () async {
    // Arrange
    when(
      () => repository.createFirstAdmin(
        name: 'Rosa',
        pin: '1234',
        recoveryCode: 'ABCDEFGH2345',
      ),
    ).thenAnswer((_) async => Success(buildUser()));

    // Act
    final result = await useCase(draft);

    // Assert
    expect(result.dataOrNull, buildUser());
  });

  test(
    'rejects a blank name, a short PIN and a code of another shape',
    () async {
      // Act
      final name = await useCase(draft.copyWith(name: ' '));
      final pin = await useCase(draft.copyWith(pin: '123'));
      final code = await useCase(draft.copyWith(recoveryCode: 'ABCD'));

      // Assert
      expect(name.errorOrNull?.message, UsersStrings.validationNameRequired);
      expect(pin.errorOrNull?.code, 'BR-111');
      expect(code.errorOrNull?.code, 'BR-116');
      verifyZeroInteractions(repository);
    },
  );
}
