import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/constants/stock_exit_strings.dart';
import 'package:licoreria_system/core/inventory/stock_exit_type.dart';

void main() {
  test('should name every stock exit as she says it', () {
    expect(StockExitType.values.map(StockExitStrings.of), [
      'Merma',
      'Autoconsumo',
      'Salida externa',
    ]);
  });
}
