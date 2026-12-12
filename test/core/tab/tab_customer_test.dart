import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/tab/tab_customer.dart';

void main() {
  const customer = TabCustomer(
    id: 'customer-1',
    name: 'Cliente Uno',
    phone: null,
    balance: 4500,
    creditLimit: 5000,
  );

  test('BR-82: a charge is warned about when it takes them over the limit', () {
    expect(customer.balanceWith(500), 5000);
    expect(customer.exceedsLimitWith(500), isFalse);
    expect(customer.exceedsLimitWith(501), isTrue);
    expect(customer.copyWith(creditLimit: 0).exceedsLimitWith(99999), isFalse);
  });
}
