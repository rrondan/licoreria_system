import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';

part 'payment_total.freezed.dart';

/// What the completed sales of a period were paid with one method, deposits
/// included. For the tab, what was sold on it, never what was paid back
/// (BR-81).
@freezed
sealed class PaymentTotal with _$PaymentTotal {
  const factory PaymentTotal({
    required PaymentMethod method,
    required int amount,
  }) = _PaymentTotal;
}
