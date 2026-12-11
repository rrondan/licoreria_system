import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/features/sales/domain/entities/payment_method.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_line.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_status.dart';

part 'sale.freezed.dart';

/// A recorded sale of the open cash session, as the sales list shows it — F7.
///
/// Who sold it and who voided it are carried by name as well as by id: the
/// list shows names, and the void is decided by the id (BR-110).
@freezed
sealed class Sale with _$Sale {
  const factory Sale({
    required String id,
    required int receiptNumber,
    required int occurredAt,
    required int total,
    required SaleStatus status,
    required String userId,
    required String userName,
    required List<SaleLine> lines,
    required List<SalePayment> payments,
    required String? voidReason,
    required int? voidedAt,
    required String? voidedByName,
  }) = _Sale;

  const Sale._();

  bool get isVoided => status == SaleStatus.voided;

  /// What was paid in cash: what a void takes back out of the drawer (BR-71).
  int get cashPart => payments
      .where((p) => p.method == PaymentMethod.cash)
      .fold(0, (total, p) => total + p.amount);

  /// The payments that never reached the drawer. A void tells her to give
  /// these back by the same means, outside the system (decided 2026-12-11).
  List<SalePayment> get paidOtherwise =>
      payments.where((p) => p.method != PaymentMethod.cash).toList();
}
