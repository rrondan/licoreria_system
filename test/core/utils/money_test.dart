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

    test(
      'should keep the sign outside the symbol when the amount is negative',
      () {
        // Arrange & Act & Assert
        // A short cash count is recorded as it is, never corrected (BR-72), so the
        // sign has to survive formatting.
        expect(Money.format(-1250), '-S/ 12.50');
      },
    );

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

  group('Money.formatForInput', () {
    test('should keep two decimals, with no symbol and no grouping', () {
      // Arrange & Act & Assert
      expect(Money.formatForInput(400), '4.00');
      expect(Money.formatForInput(5), '0.05');
      expect(Money.formatForInput(125000), '1250.00');
    });

    test('PR #8 review S1: should read back as the same céntimos', () {
      // Arrange
      const amounts = [0, 5, 450, 99999, 125000, Money.maxCentimos];

      // Act & Assert
      for (final centimos in amounts) {
        expect(Money.parse(Money.formatForInput(centimos)), centimos);
      }
    });
  });

  group('Money.parse', () {
    test('should turn a plain amount into céntimos', () {
      // Arrange & Act & Assert
      expect(Money.parse('4.50'), 450);
      expect(Money.parse('45'), 4500);
      expect(Money.parse('0.01'), 1);
    });

    test('should accept a comma as the decimal separator', () {
      // Arrange & Act & Assert
      // The numpad types '.', but muscle memory from other apps types ','.
      expect(Money.parse('4,50'), 450);
    });

    test('should strip the currency symbol and surrounding whitespace', () {
      // Arrange & Act & Assert
      expect(Money.parse('S/ 4.50'), 450);
      expect(Money.parse('  4.50  '), 450);
    });

    test('should round rather than truncate float imprecision', () {
      // Arrange & Act & Assert
      // 4.10 * 100 is 409.99999999999994 in IEEE 754 double precision.
      // Truncating would silently store 409 céntimos for a S/ 4.10 price.
      expect(Money.parse('4.10'), 410);
    });

    test('should reject an empty or blank input', () {
      // Arrange & Act & Assert
      expect(Money.parse(''), isNull);
      expect(Money.parse('   '), isNull);
    });

    test('should reject text that is not a number', () {
      // Arrange & Act & Assert
      expect(Money.parse('abc'), isNull);
      expect(Money.parse('4.5.0'), isNull);
    });

    test('should reject what double.tryParse accepts but is not an amount', () {
      // Arrange & Act & Assert
      // Each of these used to reach `.round()` and throw inside the form's
      // BLoC, which then showed no error at all (PR #1 review).
      expect(Money.parse('NaN'), isNull);
      expect(Money.parse('Infinity'), isNull);
      expect(Money.parse('1e300'), isNull);
    });

    test('should accept up to maxCentimos and reject beyond it', () {
      // Arrange & Act & Assert
      expect(Money.parse('999999.99'), Money.maxCentimos);
      expect(Money.parse('1000000'), isNull);
    });

    test('should reject a negative amount', () {
      // Arrange & Act & Assert
      // A price is never negative — unlike a cash variance (BR-72), which is a
      // different quantity with a different rule.
      expect(Money.parse('-4.50'), isNull);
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
