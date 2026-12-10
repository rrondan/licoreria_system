import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement_type.dart';

void main() {
  test('should store exactly the values the CHECK on cash_movements.type '
      'lists, in the lexicon spelling', () {
    expect(CashMovementType.values.map((type) => type.stored), [
      'sale',
      'void',
      'withdrawal',
      'cash_deposit',
      'tab_payment',
      'returnable_refund',
      'external_withdrawal',
    ]);
  });

  test('should read every stored value back to its type', () {
    for (final type in CashMovementType.values) {
      expect(CashMovementType.fromStored(type.stored), type);
    }
  });

  test('should throw on a value the CHECK would have refused, rather than '
      'guess', () {
    expect(() => CashMovementType.fromStored('cashDeposit'), throwsStateError);
  });

  test('should leave only withdrawals and cash deposits to be typed by '
      'hand (BR-73)', () {
    expect(CashMovementType.manual, [
      CashMovementType.withdrawal,
      CashMovementType.cashDeposit,
    ]);
  });
}
