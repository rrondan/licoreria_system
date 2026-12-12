import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/constants/payment_strings.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';

void main() {
  test('should name every method as she says it', () {
    expect(PaymentMethod.values.map(PaymentStrings.of), [
      'Efectivo',
      'Yape',
      'Plin',
      'Tarjeta',
      'Fiado',
    ]);
  });

  test('BR-83: a tab is never settled with the tab', () {
    expect(PaymentMethod.settling, isNot(contains(PaymentMethod.tab)));
    expect(PaymentMethod.offered, [
      ...PaymentMethod.settling,
      PaymentMethod.tab,
    ]);
  });
}
