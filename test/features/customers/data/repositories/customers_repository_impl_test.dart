import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/cash/selling_status.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/customers/data/repositories/customers_repository_impl.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/customers_fixtures.dart';
import '../../../../support/customers_mocks.dart';

void main() {
  late MockCustomersLocalDataSource dataSource;
  late CustomersRepositoryImpl repository;

  setUpAll(() => registerFallbackValue(PaymentMethod.cash));

  setUp(() {
    dataSource = MockCustomersLocalDataSource();
    repository = CustomersRepositoryImpl(dataSource);
  });

  test('ADR-0033: should drop re-emissions that change nothing', () async {
    // Arrange
    when(dataSource.watchCustomers).thenAnswer(
      (_) => Stream.fromIterable([
        [buildCustomer()],
        [buildCustomer()],
        [buildCustomer(tabBalance: 100)],
      ]),
    );
    when(() => dataSource.watchTab('customer-1')).thenAnswer(
      (_) => Stream.fromIterable([
        [buildTabCharge()],
        [buildTabCharge()],
      ]),
    );

    when(dataSource.watchSellingStatus).thenAnswer(
      (_) => Stream.fromIterable(const [
        SellingStatus.open(),
        SellingStatus.open(),
        SellingStatus.noOpenSession(),
      ]),
    );

    // Act / Assert
    expect(await repository.watchSellingStatus().toList(), hasLength(2));
    expect(await repository.watchCustomers().toList(), hasLength(2));
    expect(await repository.watchTab('customer-1').toList(), hasLength(1));
  });

  test('should re-propagate the datasource\'s error unchanged', () async {
    // Arrange
    const refused = AppError.business(
      message: 'Solo debe S/ 45.00.',
      code: 'BR-83',
      context: 'recordPayment',
    );
    when(
      () => dataSource.recordPayment(
        customerId: any(named: 'customerId'),
        amount: any(named: 'amount'),
        method: any(named: 'method'),
        userId: any(named: 'userId'),
      ),
    ).thenThrow(refused);

    // Act
    final result = await repository.recordPayment(
      customerId: 'customer-1',
      amount: 9000,
      method: PaymentMethod.cash,
      userId: 'user-admin',
    );

    // Assert
    expect(result, const Error<void, AppError>(refused));
  });

  test('should return the customer saved', () async {
    // Arrange
    when(
      () => dataSource.saveCustomer(
        id: null,
        name: 'Cliente Uno',
        phone: null,
        tabEnabled: true,
        creditLimit: 0,
        notes: null,
      ),
    ).thenAnswer((_) async => buildCustomer());

    // Act
    final result = await repository.saveCustomer(
      id: null,
      name: 'Cliente Uno',
      phone: null,
      tabEnabled: true,
      creditLimit: 0,
      notes: null,
    );

    // Assert
    expect(result.dataOrNull, buildCustomer());
  });
}
