/// How a sale is paid — `sale_payments.method`, glossary "Payment methods".
///
/// The stored string is the name. Only [cash] reaches the drawer and the cash
/// count (BR-71); Yape, Plin and card are recorded and reported apart, and
/// [tab] is money still owed: it needs a customer on the sale (INV-23).
enum PaymentMethod {
  cash,
  yape,
  plin,
  card,
  tab;

  /// The methods that bring money in: what a tab payment is made with
  /// (BR-83).
  static const List<PaymentMethod> settling = [cash, yape, plin, card];

  /// What checkout offers, in the order it shows them.
  static const List<PaymentMethod> offered = [...settling, tab];
}
