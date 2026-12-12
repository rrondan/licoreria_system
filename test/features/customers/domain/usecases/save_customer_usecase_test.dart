import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/customers/domain/entities/customer.dart';
import 'package:licoreria_system/features/customers/domain/usecases/save_customer_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/customers_fixtures.dart';
import '../../../../support/customers_mocks.dart';
import '../../../../support/user_fixtures.dart';

void main() {
  late MockCustomersRepository repository;

  setUp(() => repository = MockCustomersRepository());

  Future<Result<Customer, AppError>> save(
    CurrentUser user, {
    String name = '  Cliente Uno ',
    int creditLimit = 5000,
  }) => SaveCustomerUseCase(repository, user)(
    SaveCustomerParams(
      id: null,
      name: name,
      phone: ' ',
      tabEnabled: true,
      creditLimit: creditLimit,
      notes: ' Vecino ',
    ),
  );

  test('BR-80: should save it trimmed, the blank ones as nothing', () async {
    // Arrange
    when(
      () => repository.saveCustomer(
        id: null,
        name: 'Cliente Uno',
        phone: null,
        tabEnabled: true,
        creditLimit: 5000,
        notes: 'Vecino',
      ),
    ).thenAnswer((_) async => Success(buildCustomer()));

    // Act
    final result = await save(signedInAdmin());

    // Assert
    expect(result.dataOrNull, buildCustomer());
  });

  test('BR-80, BR-113: the assistant is refused', () async {
    final result = await save(signedInAssistant());
    expect(result.errorOrNull?.code, 'BR-113');
    verifyZeroInteractions(repository);
  });

  test('a blank name and a negative limit are refused', () async {
    final noName = await save(signedInAdmin(), name: '  ');
    final negative = await save(signedInAdmin(), creditLimit: -1);
    expect(noName.errorOrNull?.code, 'name');
    expect(negative.errorOrNull?.code, 'creditLimit');
    verifyZeroInteractions(repository);
  });
}
