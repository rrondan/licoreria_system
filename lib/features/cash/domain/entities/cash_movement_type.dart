/// What moved cash in or out of the drawer — `cash_movements.type`.
///
/// The stored values are snake_case (`cash_deposit`), which Dart names cannot
/// be, and `void` is a reserved word; so each value carries its [stored] form
/// and a converter in `core/database/converters/` maps the column. The values
/// come from `docs/product/lexicon.md`.
enum CashMovementType {
  /// Cash taken for a sale. Written by the sale, not by hand.
  sale('sale'),

  /// The reversal of a voided sale's cash (BR-24). Requires a reason.
  voidSale('void'),

  /// Cash taken out that is not a sale: paying a supplier (BR-73).
  withdrawal('withdrawal'),

  /// Cash put in that is not a sale: bringing small change (BR-73).
  cashDeposit('cash_deposit'),

  /// A customer paying down a tab in cash.
  tabPayment('tab_payment'),

  /// Cash handed back for empties (F4).
  returnableRefund('returnable_refund'),

  /// Cash received for merchandise handed out away from the counter.
  externalWithdrawal('external_withdrawal');

  const CashMovementType(this.stored);

  /// The value in the `type` column, as the `CHECK` lists it.
  final String stored;

  /// The type stored as [value]. Throws on anything else: the `CHECK` makes it
  /// unreachable, and a silent default would hide the day it was not.
  static CashMovementType fromStored(String value) =>
      values.firstWhere((type) => type.stored == value);

  /// The types she records by hand from the cash screen. Every other type is
  /// written by the operation it belongs to.
  static const List<CashMovementType> manual = [withdrawal, cashDeposit];
}
