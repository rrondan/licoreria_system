import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart_line.dart';
import 'package:licoreria_system/features/sales/domain/entities/payment_method.dart';
import 'package:licoreria_system/features/sales/domain/entities/recorded_sale.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';
import 'package:licoreria_system/features/sales/domain/usecases/record_sale_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/sales_fixtures.dart';
import '../../../../support/sales_mocks.dart';
import '../../../../support/user_fixtures.dart';

void main() {
  late MockSalesRepository repository;

  const recorded = RecordedSale(
    id: 'sale-1',
    receiptNumber: 1,
    total: 3200,
    occurredAt: 1,
  );

  setUpAll(() => registerFallbackValue(const Cart()));

  setUp(() {
    repository = MockSalesRepository();
    when(
      () => repository.recordSale(
        cart: any(named: 'cart'),
        payments: any(named: 'payments'),
        userId: any(named: 'userId'),
      ),
    ).thenAnswer((_) async => const Success(recorded));
  });

  RecordSaleUseCase build([CurrentUser? user]) =>
      RecordSaleUseCase(repository, user ?? signedInAdmin());

  Future<AppError> refusal(
    RecordSaleUseCase useCase,
    RecordSaleParams p,
  ) async {
    final result = await useCase(p);
    verifyNever(
      () => repository.recordSale(
        cart: any(named: 'cart'),
        payments: any(named: 'payments'),
        userId: any(named: 'userId'),
      ),
    );
    return (result as Error<RecordedSale, AppError>).error;
  }

  test(
    'BR-110, BR-112: the assistant sells, and the sale records who',
    () async {
      // Arrange
      final cart = cartOf([(rum(), 1)]);
      const payments = [SalePayment(method: PaymentMethod.cash, amount: 3200)];

      // Act
      final result = await build(signedInAssistant())(
        RecordSaleParams(cart: cart, payments: payments),
      );

      // Assert
      expect(result, const Success<RecordedSale, AppError>(recorded));
      verify(
        () => repository.recordSale(
          cart: cart,
          payments: payments,
          userId: 'user-assistant',
        ),
      ).called(1);
    },
  );

  test(
    'BR-22: a mixed payment that adds up to the total is accepted',
    () async {
      // Act
      final result = await build()(
        RecordSaleParams(
          cart: cartOf([(rum(), 1)]),
          payments: const [
            SalePayment(method: PaymentMethod.cash, amount: 1200),
            SalePayment(method: PaymentMethod.card, amount: 2000),
          ],
        ),
      );

      // Assert
      expect(result, isA<Success<RecordedSale, AppError>>());
    },
  );

  test('BR-22, INV-10: payments that do not add up are refused', () async {
    // Act
    final error = await refusal(
      build(),
      RecordSaleParams(
        cart: cartOf([(rum(), 1)]),
        payments: const [SalePayment(method: PaymentMethod.cash, amount: 3000)],
      ),
    );

    // Assert
    expect(error.code, 'BR-22');
  });

  test('an empty cart is refused', () async {
    final error = await refusal(
      build(),
      const RecordSaleParams(cart: Cart(), payments: []),
    );
    expect(error.code, 'cart');
  });

  test('a zero or negative payment is refused', () async {
    final error = await refusal(
      build(),
      RecordSaleParams(
        cart: cartOf([(rum(), 1)]),
        payments: const [
          SalePayment(method: PaymentMethod.cash, amount: 3200),
          SalePayment(method: PaymentMethod.yape, amount: 0),
        ],
      ),
    );
    expect(error.code, 'amount');
  });

  test('the tab is not offered yet and is refused', () async {
    final error = await refusal(
      build(),
      RecordSaleParams(
        cart: cartOf([(rum(), 1)]),
        payments: const [SalePayment(method: PaymentMethod.tab, amount: 3200)],
      ),
    );
    expect(error.code, 'amount');
  });

  test('a line with no quantity is refused', () async {
    final error = await refusal(
      build(),
      RecordSaleParams(
        cart: cartOf([(rum(), 1)]).setQuantity(0, 0),
        payments: const [],
      ),
    );
    expect(error.code, 'quantity');
  });

  test('PR #10 review, B2: a line over 999,999 is refused, whatever the UI '
      'let through', () async {
    // Arrange
    final cart = cartOf([(rum(), CartLine.maxQuantity + 1)]);

    // Act
    final error = await refusal(
      build(),
      RecordSaleParams(
        cart: cart,
        payments: [SalePayment(method: PaymentMethod.cash, amount: cart.total)],
      ),
    );

    // Assert
    expect(error.code, 'quantity');
    expect(error.message, 'La cantidad no puede pasar de 999,999.');
  });

  test('PR #10 review, B2: a total over S/ 999,999.99 is refused', () async {
    // Arrange: every line within its cap, the total past what an amount may
    // be.
    final cart = cartOf([(rum(), CartLine.maxQuantity)]);

    // Act
    final error = await refusal(
      build(),
      RecordSaleParams(
        cart: cart,
        payments: [SalePayment(method: PaymentMethod.cash, amount: cart.total)],
      ),
    );

    // Assert
    expect(error.code, 'total');
  });

  test('BR-33: more empties than the line carries are refused', () async {
    // Arrange
    final cart = cartOf([(pilsenBottle(), 2)])
        .setExchanged(0, {'prod-bottle': 3});

    // Act
    final error = await refusal(
      build(),
      RecordSaleParams(
        cart: cart,
        payments: [SalePayment(method: PaymentMethod.cash, amount: cart.total)],
      ),
    );

    // Assert
    expect(error.code, 'BR-33');
  });

  test('BR-112: nobody signed in, no sale', () async {
    final error = await refusal(
      build(CurrentUser()),
      RecordSaleParams(
        cart: cartOf([(rum(), 1)]),
        payments: const [SalePayment(method: PaymentMethod.cash, amount: 3200)],
      ),
    );
    expect(error.code, 'BR-112');
  });
}
