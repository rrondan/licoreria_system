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
}
