/// Gross profit and margin over sale lines, added one at a time.
///
/// A line with no cost (`base_unit_cost = 0`: the product has no purchase yet)
/// is left out of both, and what it sold is kept apart (BR-61). Integer
/// arithmetic throughout.
class ProfitTally {
  int _costedLines = 0;
  int _costedSubtotal = 0;
  int _profit = 0;
  int _soldWithoutCost = 0;

  void add({required int subtotal, required int unitCost, required int units}) {
    if (unitCost <= 0) {
      _soldWithoutCost += subtotal;
      return;
    }
    _costedLines++;
    _costedSubtotal += subtotal;
    _profit += subtotal - unitCost * units;
  }

  /// `null` with no line with a cost. It may be negative.
  int? get grossProfit => _costedLines == 0 ? null : _profit;

  /// [grossProfit] over what the lines with a cost sold, as a whole percent
  /// rounded half away from zero. `null` when they sold nothing.
  int? get marginPercent {
    if (_costedSubtotal == 0) return null;
    final rounded =
        (_profit.abs() * 200 + _costedSubtotal) ~/ (_costedSubtotal * 2);
    return _profit < 0 ? -rounded : rounded;
  }

  int get soldWithoutCost => _soldWithoutCost;
}
