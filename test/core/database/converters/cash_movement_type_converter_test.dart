import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/database/converters/cash_movement_type_converter.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement_type.dart';

void main() {
  const converter = CashMovementTypeConverter();

  test('should write the snake_case value, not the Dart name', () {
    expect(converter.toSql(CashMovementType.cashDeposit), 'cash_deposit');
    expect(converter.toSql(CashMovementType.voidSale), 'void');
  });

  test('should round-trip every type', () {
    for (final type in CashMovementType.values) {
      expect(converter.fromSql(converter.toSql(type)), type);
    }
  });
}
