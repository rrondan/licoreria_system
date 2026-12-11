import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/sales/data/repositories/sales_repository_impl.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart.dart';
import 'package:licoreria_system/features/sales/domain/entities/recorded_sale.dart';
import 'package:licoreria_system/features/sales/domain/entities/selling_status.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/sales_fixtures.dart';
import '../../../../support/sales_mocks.dart';

void main() {
  late MockSalesLocalDataSource dataSource;
  late SalesRepositoryImpl repository;

  setUpAll(() => registerFallbackValue(const Cart()));

  setUp(() {
    dataSource = MockSalesLocalDataSource();
    repository = SalesRepositoryImpl(dataSource);
  });

  test('ADR-0033: should drop a re-emission that changes nothing', () async {
    // Arrange
    when(dataSource.watchSellablePackagings).thenAnswer(
      (_) => Stream.fromIterable([
        [rum()],
        [rum()],
        [rum(currentStock: 11)],
      ]),
    );

    // Act
    final emissions = await repository.watchSellablePackagings().toList();

    // Assert
    expect(emissions, [
      [rum()],
      [rum(currentStock: 11)],
    ]);
  });

  test('should drop a repeated selling status', () async {
    when(dataSource.watchSellingStatus).thenAnswer(
      (_) => Stream.fromIterable([
        const SellingStatus.open(),
        const SellingStatus.open(),
        const SellingStatus.noOpenSession(),
      ]),
    );
    expect(await repository.watchSellingStatus().toList(), [
      const SellingStatus.open(),
      const SellingStatus.noOpenSession(),
    ]);
  });

  test('should return the recorded sale', () async {
    // Arrange
    const sale = RecordedSale(
      id: 'sale-1',
      receiptNumber: 7,
      total: 3200,
      occurredAt: 1,
    );
    when(
      () => dataSource.recordSale(
        cart: any(named: 'cart'),
        payments: any(named: 'payments'),
        userId: any(named: 'userId'),
      ),
    ).thenAnswer((_) async => sale);

    // Act
    final result = await repository.recordSale(
      cart: cartOf([(rum(), 1)]),
      payments: const [],
      userId: 'user-admin',
    );

    // Assert
    expect(result, const Success<RecordedSale, AppError>(sale));
  });

  test('should re-propagate the datasource\'s error unchanged', () async {
    // Arrange
    const refused = AppError.business(
      message: 'No hay caja abierta.',
      code: 'BR-20',
      context: 'recordSale',
    );
    when(
      () => dataSource.recordSale(
        cart: any(named: 'cart'),
        payments: any(named: 'payments'),
        userId: any(named: 'userId'),
      ),
    ).thenThrow(refused);

    // Act
    final result = await repository.recordSale(
      cart: cartOf([(rum(), 1)]),
      payments: const [],
      userId: 'user-admin',
    );

    // Assert
    expect(result, const Error<RecordedSale, AppError>(refused));
  });
}
