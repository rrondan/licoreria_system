import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/sales/domain/entities/payment_method.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';
import 'package:licoreria_system/features/sales/presentation/forms/checkout_amounts.dart';

void main() {
  group('roundAmounts — the next S/ 50 and S/ 100', () {
    test('rounds up from the total', () {
      expect(CheckoutAmounts.roundAmounts(3200), [5000, 10000]);
      expect(CheckoutAmounts.roundAmounts(12600), [15000, 20000]);
    });

    test('offers a shared amount once', () {
      expect(CheckoutAmounts.roundAmounts(6000), [10000]);
    });

    test('a total already round goes to the next step', () {
      expect(CheckoutAmounts.roundAmounts(5000), [10000]);
      expect(CheckoutAmounts.roundAmounts(10000), [15000, 20000]);
    });
  });

  group('change', () {
    test('is what she received above the total', () {
      expect(CheckoutAmounts.change(total: 3200, received: 5000), 1800);
    });

    test('F1 step 7: an empty "received" is the exact amount', () {
      expect(CheckoutAmounts.change(total: 3200, received: null), 0);
    });

    test('is negative when she received less', () {
      expect(CheckoutAmounts.change(total: 3200, received: 2000), -1200);
    });
  });

  group('missing — BR-22', () {
    const total = 3200;

    test('is what the mixed amounts still lack', () {
      expect(
        CheckoutAmounts.missing(
          total: total,
          parts: {PaymentMethod.cash: 2000, PaymentMethod.yape: 0},
        ),
        1200,
      );
    });

    test('is negative when they are over: mixed gives no change', () {
      expect(
        CheckoutAmounts.missing(
          total: total,
          parts: {PaymentMethod.cash: 4000},
        ),
        -800,
      );
    });

    test('is zero when they balance', () {
      expect(
        CheckoutAmounts.missing(
          total: total,
          parts: {PaymentMethod.cash: 2000, PaymentMethod.yape: 1200},
        ),
        0,
      );
    });
  });

  test('mixedPayments keeps the methods with an amount, in order', () {
    expect(
      CheckoutAmounts.mixedPayments({
        PaymentMethod.cash: 2000,
        PaymentMethod.yape: 0,
        PaymentMethod.plin: 1200,
        PaymentMethod.card: 0,
      }),
      const [
        SalePayment(method: PaymentMethod.cash, amount: 2000),
        SalePayment(method: PaymentMethod.plin, amount: 1200),
      ],
    );
  });
}
