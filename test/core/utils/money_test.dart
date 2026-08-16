import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/utils/money.dart';

void main() {
  group('Money.format', () {
    test('should render two decimals when the amount is a round number of '
        'soles', () {
      // Arrange & Act & Assert
      // S/ 4.00 is the seeded price of a Pilsen 650ml unit.
      expect(Money.format(400), 'S/ 4.00');
      expect(Money.format(4500), 'S/ 45.00');
    });

    test('should render the céntimos when the amount is not a round sol', () {
      // Arrange & Act & Assert
      expect(Money.format(450), 'S/ 4.50');
      expect(Money.format(1), 'S/ 0.01');
      expect(Money.format(0), 'S/ 0.00');
    });

    test('should group thousands when the amount is large', () {
      // Arrange & Act & Assert
      // S/ 8,000 is the NRUS category 2 monthly threshold (BR-50).
      expect(Money.format(800000), 'S/ 8,000.00');
      expect(Money.format(9600000), 'S/ 96,000.00');
    });

    test('should keep the sign outside the symbol when the amount is negative',
        () {
      // Arrange & Act & Assert
      // A short cash count is recorded as it is, never corrected (BR-72), so the
      // sign has to survive formatting.
      expect(Money.format(-1250), '-S/ 12.50');
    });

    test('should place the symbol before the number, as the receipt does', () {
      // Arrange & Act
      final formatted = Money.format(8700);

      // Assert
      // docs/hardware/escpos-printer.md writes `S/  87.00`. The screen follows the
      // receipt, not CLDR's es_PE, which trails the symbol.
      expect(formatted, startsWith('S/ '));
      expect(formatted, 'S/ 87.00');
    });
  });

  group('Money.formatBare', () {
    test('should omit the symbol and keep two decimals so a column aligns', () {
      // Arrange & Act & Assert
      expect(Money.formatBare(400), '4.00');
      expect(Money.formatBare(450), '4.50');
      expect(Money.formatBare(800000), '8,000.00');
    });
  });

  group('Money.formatQuantity', () {
    test('should render whole base units without decimals', () {
      // Arrange & Act & Assert
      // Quantities are always whole base units — prohibition 4 of CLAUDE.md.
      expect(Money.formatQuantity(0), '0');
      expect(Money.formatQuantity(75), '75');
      expect(Money.formatQuantity(1200), '1,200');
    });

    test('should keep the sign when stock is negative', () {
      // Arrange & Act
      final formatted = Money.formatQuantity(-3);

      // Assert
      // Negative stock means unrecorded goods and is shown highlighted, not
      // clamped to zero (BR-23).
      expect(formatted, '-3');
    });
  });
}
