import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement_type.dart';

import '../../../../support/cash_fixtures.dart';

void main() {
  final session = buildOpenSession(
    movements: [
      buildCashMovement(id: 'm1', type: CashMovementType.sale, amount: 2500),
      buildCashMovement(id: 'm2', type: CashMovementType.sale, amount: 1500),
      buildCashMovement(id: 'm3', amount: 1000),
      buildCashMovement(
        id: 'm4',
        type: CashMovementType.withdrawal,
        amount: -3000,
      ),
    ],
  );

  test('BR-71: expected cash is the float plus every movement, signed', () {
    // 50.00 + 25.00 + 15.00 + 10.00 − 30.00
    expect(session.expectedAmount, 7000);
  });

  test('should total each kind of movement', () {
    expect(session.totalOf(CashMovementType.sale), 4000);
    expect(session.totalOf(CashMovementType.withdrawal), -3000);
    expect(session.totalOf(CashMovementType.tabPayment), 0);
  });

  test('should be the float alone with no movements', () {
    expect(buildOpenSession().expectedAmount, 5000);
  });

  group('isFromEarlierDay — BR-76', () {
    test('should be false the same business night, after midnight', () {
      final evening = buildOpenSession(
        session: buildCashSession(
          openedAt: DateTime(2026, 12, 10, 18).millisecondsSinceEpoch,
        ),
      );
      expect(evening.isFromEarlierDay(DateTime(2026, 12, 11, 1)), isFalse);
    });

    test('should be true the next morning', () {
      final evening = buildOpenSession(
        session: buildCashSession(
          openedAt: DateTime(2026, 12, 10, 18).millisecondsSinceEpoch,
        ),
      );
      expect(evening.isFromEarlierDay(DateTime(2026, 12, 11, 9)), isTrue);
    });
  });

  test('should name a user by id, and fall back to the id', () {
    expect(session.nameOf('user-admin'), 'Rosa');
    expect(session.nameOf('user-gone'), 'user-gone');
  });

  test('UX review: should count the cash sales, a voided one included', () {
    final withVoid = buildOpenSession(
      movements: [
        ...session.movements,
        buildCashMovement(
          id: 'm5',
          type: CashMovementType.voidSale,
          amount: -2500,
          reason: 'Error',
        ),
      ],
    );
    expect(session.cashSaleCount, 2);
    expect(withVoid.cashSaleCount, 2);
  });
}
