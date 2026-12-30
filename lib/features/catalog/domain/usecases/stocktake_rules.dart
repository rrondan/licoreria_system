/// How many of one pack she counted: [count] is `null` while its field is
/// empty.
typedef PackCount = ({int factor, int? count});

/// How a stocktake typed in packs and loose units adds up (BR-65).
abstract final class StocktakeRules {
  /// The base units counted (BR-01), or `null` when nothing was typed.
  ///
  /// A pack or [looseUnits] left empty counts as 0 once another has a number.
  /// A typed 0 is a number: it says that there is none.
  static int? countedUnits({
    required List<PackCount> packs,
    required int? looseUnits,
  }) {
    if (looseUnits == null && packs.every((pack) => pack.count == null)) {
      return null;
    }
    return packs.fold<int>(
      looseUnits ?? 0,
      (total, pack) => total + pack.factor * (pack.count ?? 0),
    );
  }
}
