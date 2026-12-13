import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/domain/entities/first_admin_draft.dart';
import 'package:licoreria_system/features/users/domain/usecases/prepare_first_admin_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/users_mocks.dart';

void main() {
  late MockUsersRepository repository;
  late PrepareFirstAdminUseCase useCase;

  setUp(() {
    repository = MockUsersRepository();
    useCase = PrepareFirstAdminUseCase(repository);
  });

  test('BR-116: issues a code for her to write down, and saves '
      'nothing', () async {
    // Arrange
    when(repository.issueFirstRecoveryCode)
        .thenAnswer((_) async => const Success('ABCD-EFGH-2345'));

    // Act
    final result = await useCase(
      const PrepareFirstAdminParams(name: '  Rosa ', pin: '1234'),
    );

    // Assert
    expect(
      result.dataOrNull,
      const FirstAdminDraft(
        name: 'Rosa',
        pin: '1234',
        recoveryCode: 'ABCD-EFGH-2345',
      ),
    );
    verify(repository.issueFirstRecoveryCode).called(1);
    verifyNoMoreInteractions(repository);
  });

  test('rejects a blank name and a PIN that is not four digits (BR-111), '
      'before issuing a code', () async {
    // Act
    final name = await useCase(
      const PrepareFirstAdminParams(name: '   ', pin: '1234'),
    );
    final pin = await useCase(
      const PrepareFirstAdminParams(name: 'Rosa', pin: '12345'),
    );

    // Assert
    expect(name.errorOrNull?.message, UsersStrings.validationNameRequired);
    expect(pin.errorOrNull?.code, 'BR-111');
    verifyZeroInteractions(repository);
  });

  test('INV-24: passes on the refusal when there are users', () async {
    // Arrange
    const refusal = AppError.business(
      message: UsersStrings.usersAlreadyExist,
      code: 'INV-24',
      context: 'requireNoUsers',
    );
    when(repository.issueFirstRecoveryCode)
        .thenAnswer((_) async => const Error(refusal));

    // Act
    final result = await useCase(
      const PrepareFirstAdminParams(name: 'Rosa', pin: '1234'),
    );

    // Assert
    expect(result.errorOrNull, refusal);
  });

  test('S9: neither the PIN nor the code shows in toString', () {
    const params = PrepareFirstAdminParams(name: 'Rosa', pin: '4321');
    const draft = FirstAdminDraft(
      name: 'Rosa',
      pin: '4321',
      recoveryCode: 'RECU-PERA-2345',
    );

    expect(params.toString(), isNot(contains('4321')));
    expect(draft.toString(), isNot(contains('4321')));
    expect(draft.toString(), isNot(contains('RECU')));
  });
}
