/// What a search field holds: a barcode or a name — BR-08.
///
/// A term made of digits only is a barcode and is looked up on Enter; anything
/// else that is not blank filters by name as she types.
///
/// In `core/` because two screens search the catalog this way: the sale and the
/// purchase. Only this distinction is shared. The sale reads a quantity typed in
/// front (`6*`, or digits before a scan) on top of it; the purchase takes none,
/// since its packs have a field of their own on each line.
abstract final class SearchQuery {
  static final RegExp _digits = RegExp(r'^\d+$');

  static bool isBarcode(String term) => _digits.hasMatch(term);

  /// The name to filter by, trimmed, or `null` when [query] is blank or a code.
  static String? nameTerm(String query) {
    final term = query.trim();
    if (term.isEmpty || isBarcode(term)) return null;
    return term;
  }
}
