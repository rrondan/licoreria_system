/// The credit limit of a tab — BR-82. It warns and never blocks.
abstract final class TabLimit {
  /// Whether owing [balance] goes over [limit]. A limit of `0` means none.
  static bool isExceeded({required int balance, required int limit}) =>
      limit > 0 && balance > limit;
}
