/// What the search field holds: a code or a name — BR-08.
///
/// A term made of digits only is a barcode and is looked up on Enter; anything
/// with a letter filters by name as she types.
abstract final class SaleQuery {
  static final RegExp _digits = RegExp(r'^\d+$');

  /// The name to filter by, or `null` when [query] is empty or a code. A
  /// quantity typed as `6*` in front is not part of the name.
  static String? nameTerm(String query) {
    final star = query.indexOf('*');
    final term =
        (star > 0 && int.tryParse(query.substring(0, star).trim()) != null
                ? query.substring(star + 1)
                : query)
            .trim();
    if (term.isEmpty || isBarcode(term)) return null;
    return term;
  }

  static bool isBarcode(String term) => _digits.hasMatch(term);

  /// The quantity typed as `6*` in front, or `null` when there is none. The
  /// field shows it as "Cantidad: 6" before she adds anything.
  static int? explicitQuantity(String query) {
    final star = query.indexOf('*');
    if (star <= 0) return null;
    final quantity = int.tryParse(query.substring(0, star).trim());
    return quantity != null && quantity > 0 ? quantity : null;
  }
}
