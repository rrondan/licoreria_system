import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/features/customers/domain/entities/tab_movement.dart';
import 'package:licoreria_system/features/customers/presentation/forms/customer_labels.dart';

import '../../../../support/customers_fixtures.dart';

void main() {
  test('should count the customers and what they owe together', () {
    expect(CustomerLabels.summary(count: 1, totalOwed: 0), '1 cliente');
    expect(
      CustomerLabels.summary(count: 3, totalOwed: 16500),
      '3 clientes · deben S/ 165.00 en total',
    );
  });

  test('BR-83: a balance is owed, nothing, or theirs', () {
    expect(CustomerLabels.balance(100), 'Debe');
    expect(CustomerLabels.balance(0), 'No debe nada');
    expect(CustomerLabels.balance(-100), 'A su favor');
  });

  test('BR-82: the limit, and passing it', () {
    expect(CustomerLabels.limit(buildCustomer()), 'Sin límite');
    expect(
      CustomerLabels.limit(buildCustomer(creditLimit: 10000)),
      'Límite S/ 100.00',
    );
    expect(
      CustomerLabels.limit(
        buildCustomer(creditLimit: 10000, tabBalance: 12000),
      ),
      'Pasó su límite de S/ 100.00',
    );
  });

  test('should name each kind of movement', () {
    expect(
      CustomerLabels.movement(buildTabPayment(method: PaymentMethod.yape)),
      'Pago · Yape',
    );
    expect(CustomerLabels.movement(buildTabCharge()), 'Venta N° 7');
    expect(
      CustomerLabels.movement(buildTabCharge(receiptNumber: null)),
      'Deuda anterior',
    );
  });

  test('BR-24: what a void leaves, when the balance was in their favour '
      'too', () {
    String after(int balance, TabMovement movement) =>
        CustomerLabels.afterVoid(buildCustomer(tabBalance: balance), movement);
    final payment = buildTabPayment(amount: 1800);
    final debt = buildTabCharge(amount: 3200, receiptNumber: null);
    expect(after(500, payment), 'Cliente Uno pasa a deber S/ 23.00.');
    expect(after(-1800, payment), 'Cliente Uno queda sin deuda.');
    expect(after(2000, debt), 'Cliente Uno queda con S/ 12.00 a su favor.');
  });
}
