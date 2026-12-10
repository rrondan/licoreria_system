import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/domain/entities/admin_with_recovery_code.dart';
import 'package:licoreria_system/features/users/domain/usecases/create_first_admin_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/user_fixtures.dart';
import '../../../../support/users_mocks.dart';

void main() {
  late MockUsersRepository repository;
  late CreateFirstAdminUseCase useCase;

  setUp(() {
    repository = MockUsersRepository();
    useCase = CreateFirstAdminUseCase(repository);
  });

  test('BR-116: creates the administrator with a trimmed name and returns her '
      'recovery code', () async {
    // Arrange
    final issued = AdminWithRecoveryCode(
      admin: buildUser(),
      recoveryCode: 'ABCD-EFGH-2345',
    );
    when(() => repository.createFirstAdmin(name: 'Rosa', pin: '1234'))
        .thenAnswer((_) async => Success(issued));

    // Act
    final result = await useCase(
      const CreateFirstAdminParams(name: '  Rosa ', pin: '1234'),
    );

    // Assert
    expect(result.dataOrNull, issued);
  });

  test('rejects a blank name', () async {
    // Act
    final result = await useCase(
      const CreateFirstAdminParams(name: '   ', pin: '1234'),
    );

    // Assert
    expect(result.errorOrNull?.message, UsersStrings.validationNameRequired);
  });

  test('BR-111: rejects a PIN that is not four digits', () async {
    // Act
    final result = await useCase(
      const CreateFirstAdminParams(name: 'Rosa', pin: '12345'),
    );

    // Assert
    expect(result.errorOrNull?.code, 'BR-111');
    verifyNever(
      () => repository.createFirstAdmin(
        name: any(named: 'name'),
        pin: any(named: 'pin'),
      ),
    );
  });

  test('S9: toString never shows the PIN', () {
    const params = CreateFirstAdminParams(name: 'Rosa', pin: '4321');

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
