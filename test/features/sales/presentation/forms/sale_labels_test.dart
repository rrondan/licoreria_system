import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';
import 'package:licoreria_system/features/sales/presentation/forms/sale_labels.dart';

import '../../../../support/sales_fixtures.dart';

void main() {
  test('counts says lines and units, singular or plural', () {
    expect(SaleLabels.counts(const Cart()), 'Sin productos');
    expect(SaleLabels.counts(cartOf([(rum(), 1)])), '1 línea · 1 unidad');
    expect(
      SaleLabels.counts(cartOf([(rum(), 3), (pilsenBottle(), 5)])),
      '2 líneas · 8 unidades',
    );
  });

  test('payments names the one method, or Mixto for several (BR-22)', () {
    expect(
      SaleLabels.payments(const [
        SalePayment(method: PaymentMethod.yape, amount: 100),
      ]),
      'Yape',
    );
    expect(
      SaleLabels.payments(const [
        SalePayment(method: PaymentMethod.cash, amount: 100),
        SalePayment(method: PaymentMethod.plin, amount: 100),
      ]),
      'Mixto',
    );
  });

  test('earlierDayReason says "de ayer" only for yesterday (BR-76)', () {
    expect(
      SaleLabels.earlierDayReason(DateTime(2026, 12, 9), 1),
      'La caja abierta es de ayer. Ciérrala y abre la de hoy.',
    );
    expect(
      SaleLabels.earlierDayReason(DateTime(2026, 12, 7), 3),
      'La caja abierta es del lunes 7 dic. Ciérrala y abre la de hoy.',
    );
  });

  test('balanceAfter says what they will owe, nothing, or what stays in their '
      'favour (BR-83)', () {
    expect(SaleLabels.balanceAfter(4200), 'Con esta venta deberá S/ 42.00');
    expect(SaleLabels.balanceAfter(0), 'Con esta venta queda sin deuda');
    expect(
      SaleLabels.balanceAfter(-1800),
      'Con esta venta le quedan S/ 18.00 a su favor',
    );
  });
}
