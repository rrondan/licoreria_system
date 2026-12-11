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
}
