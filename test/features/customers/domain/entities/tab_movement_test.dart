import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/customers/domain/entities/tab_movement.dart';

import '../../../../support/customers_fixtures.dart';

void main() {
  bool admin(TabMovement m) => m.isVoidableBy(
    userId: 'user-admin',
    mayVoidOthers: true,
    mayManageCustomers: true,
  );
  bool assistant(TabMovement m) => m.isVoidableBy(
    userId: 'user-assistant',
    mayVoidOthers: false,
    mayManageCustomers: false,
  );

  test('BR-83, BR-110: a payment of the open session, their own or anyone\'s '
      'for an administrator', () {
    final own = buildTabPayment(userId: 'user-assistant');
    final others = buildTabPayment();
    expect((assistant(own), assistant(others)), (true, false));
    expect((admin(own), admin(others)), (true, true));
    expect(admin(buildTabPayment(isOfOpenSession: false)), isFalse);
    expect(admin(buildTabPayment(voidReason: 'Error')), isFalse);
  });

  test('BR-84: what was owed before, only the administrator, at any time', () {
    final debt = buildTabCharge(receiptNumber: null, notes: 'Cuaderno');
    expect(debt.isPriorDebt, isTrue);
    expect((admin(debt), assistant(debt)), (true, false));
  });

  test('BR-24: a sale\'s charge is never voided from here', () {
    expect(buildTabCharge().isPriorDebt, isFalse);
    expect(admin(buildTabCharge()), isFalse);
  });
}
