import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/sales/data/repositories/sales_repository_impl.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart.dart';
import 'package:licoreria_system/features/sales/domain/entities/recorded_sale.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_status.dart';
import 'package:licoreria_system/features/sales/domain/entities/selling_status.dart';
import 'package:licoreria_system/features/sales/domain/entities/session_sales.dart';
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
        customerId: any(named: 'customerId'),
        payments: any(named: 'payments'),
        userId: any(named: 'userId'),
        boleta: any(named: 'boleta'),
      ),
    ).thenAnswer((_) async => sale);

    // Act
    final result = await repository.recordSale(
      cart: cartOf([(rum(), 1)]),
      customerId: null,
      payments: const [],
      userId: 'user-admin',
      boleta: null,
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
        customerId: any(named: 'customerId'),
        payments: any(named: 'payments'),
        userId: any(named: 'userId'),
        boleta: any(named: 'boleta'),
      ),
    ).thenThrow(refused);

    // Act
    final result = await repository.recordSale(
      cart: cartOf([(rum(), 1)]),
      customerId: null,
      payments: const [],
      userId: 'user-admin',
      boleta: null,
    );

    // Assert
    expect(result, const Error<RecordedSale, AppError>(refused));
  });

  group('the sales list — PR #11 review, suggestion 10', () {
    test('ADR-0033: should drop a re-emission of the same sales', () async {
      // Arrange
      SessionSales listed() =>
          SessionSales(sales: [buildSale()], expectedCash: 8200);
      when(dataSource.watchSessionSales).thenAnswer(
        (_) => Stream.fromIterable([
          listed(),
          listed(),
          null,
          SessionSales(
            sales: [buildSale(status: SaleStatus.voided)],
            expectedCash: 5000,
          ),
        ]),
      );

      // Act
      final emissions = await repository.watchSessionSales().toList();

      // Assert
      expect(emissions, hasLength(3));
      expect(emissions[1], isNull);
    });

    test('should pass the void through with who may void what', () async {
      // Arrange
      when(
        () => dataSource.voidSale(
          saleId: any(named: 'saleId'),
          reason: any(named: 'reason'),
          userId: any(named: 'userId'),
          mayVoidOthers: any(named: 'mayVoidOthers'),
          allowOverdraw: any(named: 'allowOverdraw'),
        ),
      ).thenAnswer((_) async {});

      // Act
      final result = await repository.voidSale(
        saleId: 'sale-1',
        reason: 'Se equivocó',
        userId: 'user-assistant',
        mayVoidOthers: false,
        allowOverdraw: true,
      );

      // Assert
      expect(result, isA<Success<void, AppError>>());
      verify(
        () => dataSource.voidSale(
          saleId: 'sale-1',
          reason: 'Se equivocó',
          userId: 'user-assistant',
          mayVoidOthers: false,
          allowOverdraw: true,
        ),
      ).called(1);
    });

    test('should re-propagate a refused void unchanged', () async {
      // Arrange
      const refused = AppError.business(
        message: 'Solo puedes anular tus propias ventas.',
        code: 'BR-110',
        context: 'voidSale',
      );
      when(
        () => dataSource.voidSale(
          saleId: any(named: 'saleId'),
          reason: any(named: 'reason'),
          userId: any(named: 'userId'),
          mayVoidOthers: any(named: 'mayVoidOthers'),
          allowOverdraw: any(named: 'allowOverdraw'),
        ),
      ).thenThrow(refused);

      // Act
      final result = await repository.voidSale(
        saleId: 'sale-1',
        reason: 'Se equivocó',
        userId: 'user-assistant',
        mayVoidOthers: false,
        allowOverdraw: false,
      );

      // Assert
      expect(result, const Error<void, AppError>(refused));
    });
  });
}
