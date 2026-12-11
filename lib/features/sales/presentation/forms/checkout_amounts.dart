import 'package:licoreria_system/features/sales/domain/entities/payment_method.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';

/// The arithmetic of checkout, apart from the dialog that shows it — BR-22.
///
/// All in céntimos. Pulled out of the dialog so each rule has a test of its
/// own rather than only the page's (PR #10 review, suggestion 4).
abstract final class CheckoutAmounts {
  /// The round amounts offered beside "Exacto": the next S/ 50 and the next
  /// S/ 100 (answer 3 of the 2026-12-10 brief).
  static const List<int> _roundSteps = [5000, 10000];

  /// The round amounts above [total], lowest first, without repeats: for
  /// S/ 32.00, S/ 50.00 and S/ 100.00; for S/ 60.00, S/ 100.00 once. A total
  /// already round goes to the next step: S/ 50.00 offers S/ 100.00.
  static List<int> roundAmounts(int total) =>
      {for (final step in _roundSteps) (total ~/ step + 1) * step}.toList();

  /// The change for cash [received] against [total]: negative when short.
  /// An empty "received" means the exact amount (F1 step 7).
  static int change({required int total, required int? received}) =>
      (received ?? total) - total;

  /// What the mixed amounts still lack: positive when short, negative when
  /// over (mixed gives no change, BR-22), zero when they balance.
  static int missing({
    required int total,
    required Map<PaymentMethod, int> parts,
  }) => total - parts.values.fold(0, (sum, amount) => sum + amount);

  /// The payments of a mixed checkout: one per method with an amount, in the
  /// order the methods are listed.
  static List<SalePayment> mixedPayments(Map<PaymentMethod, int> parts) => [
    for (final MapEntry(key: method, value: amount) in parts.entries)
      if (amount > 0) SalePayment(method: method, amount: amount),
  ];
}
