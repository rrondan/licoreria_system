/// How a packaging may be used — `packagings.type`.
///
/// Stored as `TEXT` with a `CHECK`, never as an integer index: an integer column
/// records a position in a list, and reordering the list silently reinterprets every
/// historical row. The three names below are exactly the strings in the database
/// (`docs/product/lexicon.md` §13), which is what lets drift map the column with
/// `textEnum()` and no converter.
enum PackagingType {
  /// Merchandise arrives in it, but it is never sold this way. A `Caja x24` the
  /// supplier delivers and the store breaks open.
  purchase,

  /// Sold in it. Requires a price — INV-09.
  sale,

  /// Both bought and sold in it. The common case for `Unidad`.
  both;

  /// Whether a packaging of this type needs a price.
  ///
  /// The database enforces this as a row `CHECK` (INV-09). The getter exists so
  /// that `presentation/` can grey out the price field without restating the rule,
  /// and so that the rule is written once in a form Dart can read.
  bool get requiresPrice => this != PackagingType.purchase;
}
