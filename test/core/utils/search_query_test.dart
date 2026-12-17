import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/utils/search_query.dart';

/// What a search field holds: a barcode or a name (BR-08, BR-92). Nothing
/// typed before it is a quantity here: the sale reads its own on top.
void main() {
  group('isBarcode', () {
    test('should take digits only as a barcode', () {
      expect(SearchQuery.isBarcode('7750182000123'), isTrue);
      expect(SearchQuery.isBarcode('12'), isTrue);
    });

    test('should not take a name, a blank or a quantity mark as one', () {
      expect(SearchQuery.isBarcode('Pilsen'), isFalse);
      expect(SearchQuery.isBarcode('Pilsen 650'), isFalse);
      expect(SearchQuery.isBarcode(''), isFalse);
      expect(SearchQuery.isBarcode('6*7750182000123'), isFalse);
    });
  });

  group('nameTerm', () {
    test('should give a name trimmed', () {
      expect(SearchQuery.nameTerm('  Pilsen 650 '), 'Pilsen 650');
    });

    test('should give nothing for a barcode', () {
      expect(SearchQuery.nameTerm('7750182000123'), isNull);
      expect(SearchQuery.nameTerm(' 7750182000123 '), isNull);
    });

    test('should give nothing for an empty or blank field', () {
      expect(SearchQuery.nameTerm(''), isNull);
      expect(SearchQuery.nameTerm('   '), isNull);
    });

    test('should not read 6* in front as a quantity: it is searched as '
        'typed', () {
      expect(SearchQuery.nameTerm('6*7750182000123'), '6*7750182000123');
      expect(SearchQuery.nameTerm('6*Pilsen'), '6*Pilsen');
    });
  });
}
