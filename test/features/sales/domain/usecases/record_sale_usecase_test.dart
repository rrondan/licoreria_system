import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/constants/tab_strings.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/license/license_status.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart_line.dart';
import 'package:licoreria_system/features/sales/domain/entities/recorded_sale.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';
import 'package:licoreria_system/features/sales/domain/usecases/record_sale_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/license_mocks.dart';
import '../../../../support/printing_mocks.dart';
import '../../../../support/sales_fixtures.dart';
import '../../../../support/sales_mocks.dart';
import '../../../../support/user_fixtures.dart';

void main() {
  late MockSalesRepository repository;
  late MockReceiptPrinting printing;
  late FakeLicensing licensing;

  const recorded = RecordedSale(
    id: 'sale-1',
    receiptNumber: 1,
    total: 3200,
    occurredAt: 1,
  );

  setUpAll(() => registerFallbackValue(const Cart()));

  setUp(() {
    repository = MockSalesRepository();
    printing = MockReceiptPrinting();
    licensing = FakeLicensing();
    when(() => printing.printSale(any(), change: any(named: 'change')))
        .thenAnswer((_) async {});
    when(
      () => repository.recordSale(
        cart: any(named: 'cart'),
        customerId: any(named: 'customerId'),
        payments: any(named: 'payments'),
        userId: any(named: 'userId'),
        boleta: any(named: 'boleta'),
      ),
    ).thenAnswer((_) async => const Success(recorded));
  });

  RecordSaleUseCase build([CurrentUser? user]) => RecordSaleUseCase(
    repository,
    user ?? signedInAdmin(),
    printing,
    licensing,
  );

  Future<AppError> refusal(
    RecordSaleUseCase useCase,
    RecordSaleParams p,
  ) async {
    final result = await useCase(p);
    verifyNever(
      () => repository.recordSale(
        cart: any(named: 'cart'),
        customerId: any(named: 'customerId'),
        payments: any(named: 'payments'),
        userId: any(named: 'userId'),
        boleta: any(named: 'boleta'),
      ),
    );
    return (result as Error<RecordedSale, AppError>).error;
  }

  final oneRum = RecordSaleParams(
    change: 0,
    cart: cartOf([(rum(), 1)]),
    payments: const [SalePayment(method: PaymentMethod.cash, amount: 3200)],
  );

  test('BR-128: with no license that sells it should be refused, and nothing '
      'recorded or printed', () async {
    final day = DateTime(2027, 3);
    const missing =
        'Falta una licencia vigente para vender. Cárgala en «Licencia», en el '
        'menú de tu nombre.';
    for (final (status, message) in [
      (const LicenseStatus.none(), missing),
      (LicenseStatus.expired(until: day, now: day), missing),
      (
        LicenseStatus.clockBehind(now: day),
        'La fecha de la computadora está atrasada. Corrígela en Windows para '
            'vender.',
      ),
      (
        const LicenseStatus.unreadable(),
        'No se pudo leer la licencia. Cierra el programa y vuelve a abrirlo.',
      ),
    ]) {
      licensing.status = status;

      final error = await refusal(build(), oneRum);

      expect(
        error,
        isA<BusinessError>()
            .having((e) => e.message, 'message', message)
            .having((e) => e.code, 'code', 'BR-128'),
      );
    }
    verifyNever(() => printing.printSale(any(), change: any(named: 'change')));
  });

  test('BR-128: it should sell until the grace is over, and in a '
      'demo', () async {
    final day = DateTime(2027, 3);
    for (final status in [
      const LicenseStatus.notRequired(),
      LicenseStatus.expiring(until: day, isLastDay: true),
      LicenseStatus.grace(until: day),
    ]) {
      licensing.status = status;

      expect(await build()(oneRum), isA<Success<RecordedSale, AppError>>());
    }
  });

  test('BR-128: nobody signed in, an empty cart and a wrong payment should be '
      'refused before the license is looked at', () async {
    licensing.status = const LicenseStatus.none();

    final codes = [
      (await refusal(build(CurrentUser()), oneRum)).code,
      (await refusal(build(), oneRum.copyWith(cart: const Cart()))).code,
      (await refusal(build(), oneRum.copyWith(payments: const []))).code,
    ];

    expect(codes, ['BR-112', 'cart', 'amount']);
    expect(licensing.checks, 0);
  });

  test(
    'BR-110, BR-112: the assistant sells, and the sale records who',
    () async {
      // Arrange
      final cart = cartOf([(rum(), 1)]);
      const payments = [SalePayment(method: PaymentMethod.cash, amount: 3200)];

      // Act
      final result = await build(signedInAssistant())(
        RecordSaleParams(change: 0, cart: cart, payments: payments),
      );

      // Assert
      expect(result, const Success<RecordedSale, AppError>(recorded));
      verify(
        () => repository.recordSale(
          cart: cart,
          customerId: null,
          payments: payments,
          userId: 'user-assistant',
          boleta: null,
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
          change: 0,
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
        change: 0,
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
      const RecordSaleParams(change: 0, cart: Cart(), payments: []),
    );
    expect(error.code, 'cart');
  });

  test('a zero or negative payment is refused', () async {
    final error = await refusal(
      build(),
      RecordSaleParams(
        change: 0,
        cart: cartOf([(rum(), 1)]),
        payments: const [
          SalePayment(method: PaymentMethod.cash, amount: 3200),
          SalePayment(method: PaymentMethod.yape, amount: 0),
        ],
      ),
    );
    expect(error.code, 'amount');
  });

  test('INV-23: rejects a tab payment without a customer', () async {
    final error = await refusal(
      build(),
      RecordSaleParams(
        change: 0,
        cart: cartOf([(rum(), 1)]),
        payments: const [SalePayment(method: PaymentMethod.tab, amount: 3200)],
      ),
    );
    expect(error.code, 'INV-23');
    expect(error.message, TabStrings.customerRequired);
  });

  test('BR-80: a sale on the tab carries its customer', () async {
    // Arrange
    final cart = cartOf([(rum(), 1)]);
    const payments = [
      SalePayment(method: PaymentMethod.cash, amount: 2000),
      SalePayment(method: PaymentMethod.tab, amount: 1200),
    ];

    // Act
    final result = await build()(
      RecordSaleParams(
        change: 0,
        cart: cart,
        payments: payments,
        customerId: 'customer-1',
      ),
    );

    // Assert
    expect(result, const Success<RecordedSale, AppError>(recorded));
    verify(
      () => repository.recordSale(
        cart: cart,
        payments: payments,
        customerId: 'customer-1',
        userId: 'user-admin',
        boleta: null,
      ),
    ).called(1);
  });

  test('a line with no quantity is refused', () async {
    final error = await refusal(
      build(),
      RecordSaleParams(
        change: 0,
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
        change: 0,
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
        change: 0,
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
        change: 0,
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
        change: 0,
        cart: cartOf([(rum(), 1)]),
        payments: const [SalePayment(method: PaymentMethod.cash, amount: 3200)],
      ),
    );
    expect(error.code, 'BR-112');
  });

  group('the receipt (ADR-0027)', () {
    test(
      'BR-90: a recorded sale queues its receipt, with the change given',
      () async {
        // Act
        await build()(
          RecordSaleParams(
            cart: cartOf([(rum(), 1)]),
            payments: const [
              SalePayment(method: PaymentMethod.cash, amount: 3200),
            ],
            change: 1800,
          ),
        );

        // Assert
        verify(() => printing.printSale('sale-1', change: 1800)).called(1);
      },
    );

    test('prohibition 10: a receipt that never finishes queuing does not hold '
        'the sale up', () async {
      // Arrange
      when(() => printing.printSale(any(), change: any(named: 'change')))
          .thenAnswer((_) => Completer<void>().future);

      // Act
      final result = await build()(
        RecordSaleParams(
          cart: cartOf([(rum(), 1)]),
          payments: const [
            SalePayment(method: PaymentMethod.cash, amount: 3200),
          ],
          change: 0,
        ),
      );

      // Assert
      expect(result, const Success<RecordedSale, AppError>(recorded));
    });

    test('a refused sale prints nothing', () async {
      // Act
      await build(CurrentUser())(
        RecordSaleParams(
          cart: cartOf([(rum(), 1)]),
          payments: const [
            SalePayment(method: PaymentMethod.cash, amount: 3200),
          ],
          change: 0,
        ),
      );

      // Assert
      verifyNever(
        () => printing.printSale(any(), change: any(named: 'change')),
      );
    });
  });
}
