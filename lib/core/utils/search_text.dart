/// Finding a name as she types it: case and accents do not count (BR-08).
abstract final class SearchText {
  /// Whether [text] holds every word of [query]. A blank query matches all.
  static bool matches(String text, String query) {
    final normalized = normalize(text);
    return words(query).every(normalized.contains);
  }

  /// Those of [items] whose text [matches] the query: first the one that is
  /// exactly it, then those that start with it, then the rest. Within each
  /// they keep their order.
  static List<T> closestFirst<T>(
    Iterable<T> items,
    String query, {
    required String Function(T) textOf,
  }) {
    final typed = words(query).join(' ');
    final exact = <T>[];
    final starting = <T>[];
    final rest = <T>[];
    for (final item in items) {
      final text = textOf(item);
      if (!matches(text, query)) continue;
      final normalized = normalize(text);
      if (normalized == typed) {
        exact.add(item);
      } else if (normalized.startsWith(typed)) {
        starting.add(item);
      } else {
        rest.add(item);
      }
    }
    return [...exact, ...starting, ...rest];
  }

  /// The words of [query], normalized, blanks left out.
  static List<String> words(String query) =>
      normalize(query).split(' ').where((w) => w.isNotEmpty).toList();

  static String normalize(String text) {
    final buffer = StringBuffer();
    for (final rune in text.toLowerCase().runes) {
      final char = String.fromCharCode(rune);
      buffer.write(_unaccented[char] ?? char);
    }
    return buffer.toString();
  }

  static const Map<String, String> _unaccented = {
    'á': 'a',
    'é': 'e',
    'í': 'i',
    'ó': 'o',
    'ú': 'u',
    'ü': 'u',
    'ñ': 'n',
  };
}
