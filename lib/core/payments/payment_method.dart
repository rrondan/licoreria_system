/// How a sale is paid — `sale_payments.method`, glossary "Payment methods".
///
/// The stored string is the name. Only [cash] reaches the drawer and the cash
/// count (BR-71); Yape, Plin and card are recorded and reported apart.
///
/// [tab] is in the schema's `CHECK`, but checkout does not offer it yet: the tab
/// arrives with customers, in its own pull request, and needs a customer on the
/// sale (INV-23).
enum PaymentMethod {
  cash,
  yape,
  plin,
  card,
  tab;

  /// What checkout offers today, in the order it shows them.
  static const List<PaymentMethod> offered = [cash, yape, plin, card];
}
