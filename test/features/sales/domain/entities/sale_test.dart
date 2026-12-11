import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/sales/domain/entities/payment_method.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_status.dart';

import '../../../../support/sales_fixtures.dart';

void main() {
  const mixed = [
    SalePayment(method: PaymentMethod.cash, amount: 2000),
    SalePayment(method: PaymentMethod.yape, amount: 800),
    SalePayment(method: PaymentMethod.cash, amount: 400),
  ];

  test('cashPart: what a void takes out of the drawer, cash only (BR-71)', () {
    expect(buildSale(total: 3200, payments: mixed).cashPart, 2400);
  });

  test('paidOtherwise: what is given back outside the system', () {
    expect(buildSale(total: 3200, payments: mixed).paidOtherwise, [
      const SalePayment(method: PaymentMethod.yape, amount: 800),
    ]);
  });

  test('isVoided follows the status', () {
    expect(buildSale().isVoided, isFalse);
    expect(buildSale(status: SaleStatus.voided).isVoided, isTrue);
  });
}
