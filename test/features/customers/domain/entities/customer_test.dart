import 'package:flutter_test/flutter_test.dart';

import '../../../../support/customers_fixtures.dart';

void main() {
  test('BR-82: over the limit only above it, and never without one', () {
    expect(buildCustomer(tabBalance: 100).isOverLimit, isFalse);
    expect(
      buildCustomer(tabBalance: 100, creditLimit: 100).isOverLimit,
      isFalse,
    );
    expect(
      buildCustomer(tabBalance: 101, creditLimit: 100).isOverLimit,
      isTrue,
    );
  });
}
