import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/sales/domain/entities/payment_method.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_line.dart';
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

  test('merchandiseTotal leaves the deposits out (BR-103)', () {
    const deposit = SaleLine(
      productName: 'Envase Pilsen 650ml',
      packagingName: 'Envase',
      packagingQuantity: 2,
      unitPrice: 50,
      appliedChilledSurcharge: 0,
      subtotal: 100,
      isReturnableLine: true,
    );
    expect(
      buildSale(total: 3300, lines: const [rumLine, deposit]).merchandiseTotal,
      3200,
    );
  });

  test('hasTabPart: a sale with any tab payment (PR #11 review, 6)', () {
    expect(buildSale().hasTabPart, isFalse);
    expect(
      buildSale(
        payments: const [
          SalePayment(method: PaymentMethod.cash, amount: 2000),
          SalePayment(method: PaymentMethod.tab, amount: 1200),
        ],
      ).hasTabPart,
      isTrue,
    );
  });

  test('BR-110: isVoidableBy her own sale, or anyone\'s for an '
      'administrator', () {
    final sale = buildSale(userId: 'user-assistant');
    expect(
      sale.isVoidableBy(userId: 'user-assistant', mayVoidOthers: false),
      isTrue,
    );
    expect(
      sale.isVoidableBy(userId: 'user-other', mayVoidOthers: false),
      isFalse,
    );
    expect(
      sale.isVoidableBy(userId: 'user-admin', mayVoidOthers: true),
      isTrue,
    );
  });

  test('SalePayment.cashPartOf sums the cash payments only', () {
    expect(SalePayment.cashPartOf(mixed), 2400);
    expect(SalePayment.cashPartOf(const []), 0);
  });
}
