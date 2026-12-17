import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/core/boleta/undocumented_sales.dart';
import 'package:licoreria_system/features/printing/domain/entities/receipt.dart';

part 'closing_summary.freezed.dart';

/// What the closing summary says — F6 step 6, BR-74 — read from a closed cash
/// session, its sales and its cash movements. The renderer turns it into
/// bytes; the template is `docs/hardware/escpos-printer.md`, "Closing summary
/// layout". Every amount is in céntimos.
@freezed
sealed class ClosingSummary with _$ClosingSummary {
  const factory ClosingSummary({
    /// The business day the session was opened on (ADR-0030).
    required DateTime businessDay,

    /// Epoch milliseconds, and who did it (BR-112).
    required int openedAt,
    required String openedBy,
    required int closedAt,
    required String closedBy,

    required int completedSales,

    /// Counted apart, and in none of the amounts sold (BR-102).
    required int voidedSales,

    /// What was sold, the returnable deposits left out (BR-103).
    required int merchandise,
    required int deposits,
    required int discounts,

    /// What the completed sales were paid with: every method checkout offers,
    /// those with nothing included. Only cash reaches the drawer (BR-71); what
    /// went on the tab is sold and not yet paid (BR-81).
    required List<ReceiptPayment> payments,

    /// What customers paid of their tabs in this session, by method, the
    /// voided ones left out (BR-83). Apart from [payments]: what it settles
    /// was sold before. Empty when nobody paid.
    required List<ReceiptPayment> tabPayments,

    required int openingFloat,

    /// The cash every sale brought in, the ones voided later included: their
    /// cash going back out is [voids].
    required int cashSales,

    /// The cash every tab payment brought in, the ones voided later included,
    /// as in [cashSales].
    required int cashTabPayments,
    required int voids,

    /// Each with its reason, as stored (decided 2026-12-11).
    required List<ClosingMovement> cashDeposits,

    /// The cash of the goods paid for as they left with no sale (BR-63).
    required List<ClosingMovement> externalWithdrawals,
    required List<ClosingMovement> withdrawals,

    /// Cash given for empties with no purchase (BR-34), negative.
    required int returnableRefunds,

    /// Any movement of a type with no line of its own, so what is printed
    /// always adds up to [expectedAmount].
    required int otherMovements,

    /// As stored at the close, never computed again (BR-72).
    required int expectedAmount,
    required int countedAmount,
    required int variance,
    required String? notes,

    /// The sales with no Boleta, and the day's consolidated one if she filled
    /// it in (BR-43), "001-000051".
    required UndocumentedSales undocumented,
    required String? consolidatedBoleta,

    /// Printed again from Caja: the paper says so.
    required bool isReprint,
  }) = _ClosingSummary;

  const ClosingSummary._();

  /// What the completed sales sold, paid or on the tab.
  int get totalSold =>
      payments.fold(0, (total, payment) => total + payment.amount);

  int get totalTabPaid =>
      tabPayments.fold(0, (total, payment) => total + payment.amount);
}

/// A cash deposit, an external withdrawal or a withdrawal: its reason and its
/// signed amount.
@freezed
sealed class ClosingMovement with _$ClosingMovement {
  const factory ClosingMovement({required String reason, required int amount}) =
      _ClosingMovement;
}
