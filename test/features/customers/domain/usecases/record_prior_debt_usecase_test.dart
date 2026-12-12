import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/customers/domain/usecases/record_prior_debt_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/customers_mocks.dart';
import '../../../../support/user_fixtures.dart';

void main() {
  late MockCustomersRepository repository;

  setUp(() => repository = MockCustomersRepository());

  Future<Result<void, AppError>> record(
    CurrentUser user, {
    int amount = 4500,
    String notes = ' Cuaderno ',
  }) => RecordPriorDebtUseCase(repository, user)(
    RecordPriorDebtParams(
      customerId: 'customer-1',
      amount: amount,
      notes: notes,
    ),
  );

  test('BR-84: should record it with where it comes from', () async {
    // Arrange
    when(
      () => repository.recordPriorDebt(
        customerId: 'customer-1',
        amount: 4500,
        notes: 'Cuaderno',
        userId: 'user-admin',
      ),
    ).thenAnswer((_) async => const Success(null));

    // Act
    final result = await record(signedInAdmin());

    // Assert
    expect(result, const Success<void, AppError>(null));
  });

  test('BR-84: the assistant, nothing owed, or no note is refused', () async {
    final assistant = await record(signedInAssistant());
    final nothing = await record(signedInAdmin(), amount: 0);
    final noNote = await record(signedInAdmin(), notes: '  ');
    expect(assistant.errorOrNull?.code, 'BR-113');
    expect(nothing.errorOrNull?.code, 'amount');
    expect(noNote.errorOrNull?.code, 'BR-84');
    verifyZeroInteractions(repository);
  });
}
