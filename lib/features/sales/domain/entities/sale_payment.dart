import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/features/sales/domain/entities/payment_method.dart';

part 'sale_payment.freezed.dart';

/// One payment of a sale — `sale_payments`. A mixed payment is several
/// (BR-22). The amount is what is applied to the sale, never what was handed
/// over: change is not persisted.
@freezed
sealed class SalePayment with _$SalePayment {
  const factory SalePayment({
    required PaymentMethod method,
    required int amount,
  }) = _SalePayment;

  /// What of [payments] was paid in cash: the only part that reaches the
  /// drawer (BR-71), and so what a sale adds to it and a void takes back
  /// out. Yape, Plin, card and tab never touch it. The one place this rule
  /// is written (PR #11 review, suggestion 8).
  static int cashPartOf(Iterable<SalePayment> payments) => payments
      .where((p) => p.method == PaymentMethod.cash)
      .fold(0, (total, p) => total + p.amount);
}
