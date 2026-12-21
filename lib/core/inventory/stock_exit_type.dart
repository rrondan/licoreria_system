/// Why merchandise left without a sale — BR-62, BR-63. One of the values of
/// `stock_movements.type`.
///
/// The stored values are snake_case (`own_use`), which Dart names cannot be, so
/// each value carries its [stored] form, as the cash movements' types do. There
/// is no manual adjustment here: the stocktake is the adjustment (BR-65).
enum StockExitType {
  /// Broken, expired or stolen.
  shrinkage('shrinkage'),

  /// Consumed by the shopkeeper or her family. No money comes in.
  ownUse('own_use'),

  /// Handed to a third party away from the counter. It may have been paid in
  /// cash (BR-63).
  externalWithdrawal('external_withdrawal');

  const StockExitType(this.stored);

  /// The value in the `type` column, as the `CHECK` lists it.
  final String stored;
}
