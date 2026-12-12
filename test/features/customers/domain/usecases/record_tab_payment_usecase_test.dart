import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/customers/domain/usecases/record_tab_payment_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/customers_mocks.dart';
import '../../../../support/user_fixtures.dart';

void main() {
  late MockCustomersRepository repository;

  setUp(() => repository = MockCustomersRepository());

  Future<Result<void, AppError>> pay(
    CurrentUser user, {
    int amount = 2000,
    PaymentMethod method = PaymentMethod.plin,
  }) => RecordTabPaymentUseCase(repository, user)(
    RecordTabPaymentParams(
      customerId: 'customer-1',
      amount: amount,
      method: method,
    ),
  );

  test('BR-110, BR-112: the assistant takes a payment, and it says '
      'who', () async {
    // Arrange
    when(
      () => repository.recordPayment(
        customerId: 'customer-1',
        amount: 2000,
        method: PaymentMethod.plin,
        userId: 'user-assistant',
      ),
    ).thenAnswer((_) async => const Success(null));

    // Act
    final result = await pay(signedInAssistant());

    // Assert
    expect(result, const Success<void, AppError>(null));
  });

  test('nobody signed in, nothing to pay, or paying with the tab is '
      'refused', () async {
    final nobody = await pay(CurrentUser());
    final nothing = await pay(signedInAdmin(), amount: 0);
    final withTab = await pay(signedInAdmin(), method: PaymentMethod.tab);
    expect(nobody.errorOrNull?.code, 'BR-112');
    expect(nothing.errorOrNull?.code, 'amount');
    expect(withTab.errorOrNull?.code, 'method');
    verifyZeroInteractions(repository);
  });
}
