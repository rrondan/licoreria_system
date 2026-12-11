import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/sales/presentation/forms/sale_query.dart';

void main() {
  test('BR-08: letters filter by name', () {
    expect(SaleQuery.nameTerm(' ron '), 'ron');
  });

  test('digits only are a code, not a name', () {
    expect(SaleQuery.nameTerm('7751234000011'), isNull);
    expect(SaleQuery.isBarcode('7751234000011'), isTrue);
  });

  test('a quantity in front is not part of the name or the code', () {
    expect(SaleQuery.nameTerm('6*pilsen'), 'pilsen');
    expect(SaleQuery.nameTerm('6*7751234000011'), isNull);
  });

  test('an empty field filters nothing', () {
    expect(SaleQuery.nameTerm(''), isNull);
    expect(SaleQuery.nameTerm('6*'), isNull);
  });

  test('explicitQuantity reads the 6* in front, and nothing else', () {
    expect(SaleQuery.explicitQuantity('6*pilsen'), 6);
    expect(SaleQuery.explicitQuantity('12*7751234000011'), 12);
    expect(SaleQuery.explicitQuantity('pilsen'), isNull);
    expect(SaleQuery.explicitQuantity('0*pilsen'), isNull);
    expect(SaleQuery.explicitQuantity('*pilsen'), isNull);
  });

  group('PR #10 review, B2: a typed quantity is 1 to 999,999', () {
    test('quantity accepts whole numbers up to six digits', () {
      expect(SaleQuery.quantity('1'), 1);
      expect(SaleQuery.quantity(' 999999 '), 999999);
    });

    test('quantity refuses zero, signs, seven digits and overflow', () {
      for (final text in [
        '0',
        '-3',
        '+3',
        '1000000',
        '7750182000123',
        '99999999999999999999',
        '',
      ]) {
        expect(SaleQuery.quantity(text), isNull, reason: text);
      }
    });

    test('explicitQuantity shows no chip for a quantity that is not one', () {
      expect(SaleQuery.explicitQuantity('1000000*pilsen'), isNull);
      expect(SaleQuery.explicitQuantity('-3*pilsen'), isNull);
    });

    test('a signed or huge prefix is still not part of the name', () {
      expect(SaleQuery.nameTerm('-3*cerveza'), 'cerveza');
      expect(SaleQuery.nameTerm('99999999999999999999*cerveza'), 'cerveza');
    });
  });
}
