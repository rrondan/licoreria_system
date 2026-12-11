/// What a queued print is — `print_queue.type`.
///
/// The stored values are snake_case, which Dart names cannot be; each value
/// carries its [stored] form, as `CashMovementType` does.
enum PrintJobType {
  /// A sale's receipt, queued at checkout.
  saleReceipt('sale_receipt'),

  /// The closing summary (BR-74). Not written yet: the next pull request.
  sessionClose('session_close'),

  /// A sale's receipt again, from the Ventas tab.
  reprint('reprint');

  const PrintJobType(this.stored);

  final String stored;

  /// The type stored as [value]. Throws on anything else: the `CHECK` makes
  /// it impossible.
  static PrintJobType fromStored(String value) =>
      values.firstWhere((type) => type.stored == value);
}
