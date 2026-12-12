import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/core/boleta/boleta.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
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

    /// Whose tab part of it went on (BR-80), `null` when none did.
    required String? customerName,
    required String? voidReason,
    required int? voidedAt,
    required String? voidedByName,

    /// The one she filled in from the book for this sale (BR-41).
    required Boleta? boleta,
  }) = _Sale;

  const Sale._();

  bool get isVoided => status == SaleStatus.voided;

  /// What was paid in cash: what a void takes back out of the drawer (BR-71).
  int get cashPart => SalePayment.cashPartOf(payments);

  /// What was sold, without the returnable deposits: deposits are not
  /// revenue (BR-103, decided 2026-12-11 for the sales list's total).
  int get merchandiseTotal => lines
      .where((l) => !l.isReturnableLine)
      .fold(0, (total, l) => total + l.subtotal);

  /// What was left on the customer's tab: what a void takes off their debt
  /// (BR-24).
  int get tabPart => SalePayment.tabPartOf(payments);

  /// BR-110: [userId] may void this sale if it is theirs, or anyone's with
  /// [mayVoidOthers] (an administrator). The list asks it to show the button;
  /// the transaction asks the same of the stored row.
  bool isVoidableBy({required String userId, required bool mayVoidOthers}) =>
      this.userId == userId || mayVoidOthers;

  /// The payments that never reached the drawer. A void tells her to give
  /// these back by the same means, outside the system (decided 2026-12-11).
  /// What went on the tab was not paid: see [tabPart].
  List<SalePayment> get paidOtherwise => payments
      .where(
        (p) => p.method != PaymentMethod.cash && p.method != PaymentMethod.tab,
      )
      .toList();
}
