import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/utils/search_text.dart';

void main() {
  test('should find every word, in any order, without accents or case', () {
    expect(SearchText.matches('José Pérez', 'perez jose'), isTrue);
    expect(SearchText.matches('José Pérez', 'PÉR'), isTrue);
    expect(SearchText.matches('José Pérez', 'perez luis'), isFalse);
  });

  test('should match everything when nothing was typed', () {
    expect(SearchText.matches('Cliente Uno', ''), isTrue);
    expect(SearchText.matches('Cliente Uno', '   '), isTrue);
  });
}
