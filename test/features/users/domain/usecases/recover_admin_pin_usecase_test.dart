import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/domain/entities/admin_with_recovery_code.dart';
import 'package:licoreria_system/features/users/domain/usecases/recover_admin_pin_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/user_fixtures.dart';
import '../../../../support/users_mocks.dart';

void main() {
  late MockUsersRepository repository;
  late RecoverAdminPinUseCase useCase;

  setUp(() {
    repository = MockUsersRepository();
    useCase = RecoverAdminPinUseCase(repository);
  });

  test('BR-116: accepts the code as written on paper — lower case, dashes, '
      'spaces', () async {
    // Arrange
    final issued = AdminWithRecoveryCode(
      admin: buildUser(),
      recoveryCode: 'WXYZ-2345-ABCD',
    );
    when(
      () => repository.recoverAdminPin(
        recoveryCode: 'RECUPERA2345',
        newPin: '4321',
      ),
    ).thenAnswer((_) async => Success(issued));

    // Act
    final result = await useCase(
      const RecoverAdminPinParams(
        recoveryCode: ' recu-pera 2345 ',
        newPin: '4321',
      ),
    );

    // Assert
    expect(result.dataOrNull, issued);
  });

  test(
    'BR-116: rejects a code of the wrong length before looking it up',
    () async {
      // Act
      final result = await useCase(
        const RecoverAdminPinParams(recoveryCode: 'ABCD-EFGH', newPin: '4321'),
      );

      // Assert
      expect(
        result.errorOrNull?.message,
        UsersStrings.validationRecoveryCodeFormat,
      );
      verifyNever(
        () => repository.recoverAdminPin(
          recoveryCode: any(named: 'recoveryCode'),
          newPin: any(named: 'newPin'),
        ),
      );
    },
  );

  test('BR-111: rejects a new PIN that is not four digits', () async {
    // Act
    final result = await useCase(
      const RecoverAdminPinParams(recoveryCode: 'RECU-PERA-2345', newPin: '12'),
    );

    // Assert
    expect(result.errorOrNull?.code, 'BR-111');
  });

  test('S9: toString never shows the code or the new PIN', () {
    const params = RecoverAdminPinParams(
      recoveryCode: 'RECU-PERA-2345',
      newPin: '4321',
    );

    expect(params.toString(), isNot(contains('RECU')));
    expect(params.toString(), isNot(contains('4321')));
  });

  test('S9: the issued code never shows in toString', () {
    final issued = AdminWithRecoveryCode(
      admin: buildUser(),
      recoveryCode: 'RECU-PERA-2345',
    );

    expect(issued.toString(), isNot(contains('RECU')));
    expect(issued.toString(), contains('Rosa'));
  });
}
