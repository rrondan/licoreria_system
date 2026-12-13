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

  test('alphabetical puts accents, Ñ and capitals in their place, and keeps '
      'the order of equals', () {
    final names = [
      (1, 'Zoila'),
      (2, 'Ñato'),
      (3, 'rosa'),
      (4, 'Ángela'),
      (5, 'Rosa'),
      (6, 'Óscar'),
    ];
    expect(
      SearchText.alphabetical(names, textOf: (n) => n.$2).map((n) => n.$1),
      [4, 2, 6, 3, 5, 1],
    );
  });

  group('closestFirst', () {
    List<String> search(String query) => SearchText.closestFirst(
      ['Ana Rosa', 'José Pérez', 'Maria Rosa', 'Rosa', 'Rosalía', 'Rosa Díaz'],
      query,
      textOf: (name) => name,
    );

    test('should put the exact name first, then those that start with what '
        'was typed, then the rest', () {
      expect(search('rosa'), [
        'Rosa',
        'Rosalía',
        'Rosa Díaz',
        'Ana Rosa',
        'Maria Rosa',
      ]);
    });

    test('should leave accents, case and spare spaces out of it', () {
      expect(search(' ROSÁ  díaz ').first, 'Rosa Díaz');
      expect(search('perez jose'), ['José Pérez']);
    });

    test('should keep every one in its order when nothing was typed', () {
      expect(search(' '), [
        'Ana Rosa',
        'José Pérez',
        'Maria Rosa',
        'Rosa',
        'Rosalía',
        'Rosa Díaz',
      ]);
    });
  });
}
