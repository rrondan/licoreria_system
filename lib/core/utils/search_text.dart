/// Finding a name as she types it: case and accents do not count (BR-08).
abstract final class SearchText {
  /// Whether [text] holds every word of [query]. A blank query matches all.
  static bool matches(String text, String query) {
    final normalized = normalize(text);
    return words(query).every(normalized.contains);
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
