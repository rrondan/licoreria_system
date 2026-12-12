import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';

part 'receipt.freezed.dart';

/// What a sale's receipt says, read from the sale's snapshots — never from
/// the live catalog (prohibition 9). The renderer turns it into bytes; the
/// template is `docs/hardware/escpos-printer.md`, "Receipt layout".
@freezed
sealed class Receipt with _$Receipt {
  const factory Receipt({
    /// The store's header and footer, from `store`. `null` before the store
    /// is set up: the receipt prints without them.
    required ReceiptStore? store,
    required int receiptNumber,

    /// When the sale was recorded, epoch milliseconds.
    required int occurredAt,

    /// The business day, only when it is not the calendar date of
    /// [occurredAt] — a sale after midnight (ADR-0030).
    required DateTime? businessDay,

    /// The merchandise, in the order sold.
    required List<ReceiptLine> lines,

    /// The returnable deposits, in a block of their own after the
    /// merchandise: a deposit line is not linked to the product that charged
    /// it (decided 2026-12-11).
    required List<ReceiptLine> deposits,

    /// Céntimos: the merchandise, the surcharges and the deposits.
    required int subtotal,

    /// Céntimos, `0` when none was given.
    required int discount,
    required int total,
    required List<ReceiptPayment> payments,

    /// The Boleta from the book she filled in for this sale, "B001-000123",
    /// or `null` when none was (BR-41).
    required String? boleta,

    /// Whose tab part of it went on, or `null` when none did. Their balance is
    /// left out: a receipt lies around in sight (BR-85).
    required String? customerName,

    /// What she gave back from the cash, known at checkout only. `null` on a
    /// reprint: it was never stored (BR-22).
    required int? change,

    /// Printed again from the Ventas tab: the receipt says so.
    required bool isReprint,

    /// Open the cash drawer on the first attempt: a sale paid partly in cash,
    /// and not a reprint (BR-94).
    required bool opensCashDrawer,
  }) = _Receipt;
}

/// The store's own lines on the receipt — `store`.
@freezed
sealed class ReceiptStore with _$ReceiptStore {
  const factory ReceiptStore({
    required String tradeName,
    required String ruc,
    required String address,
    required String? phone,
    required String? footer,
  }) = _ReceiptStore;
}

/// One line of the receipt: how many, what, and how much in all.
@freezed
sealed class ReceiptLine with _$ReceiptLine {
  const factory ReceiptLine({
    required int quantity,
    required String description,

    /// Céntimos: the ambient price times the quantity, the surcharge apart.
    required int amount,

    /// Céntimos: the chilled surcharge times the quantity, printed indented
    /// under the line as "HELADA" (BR-18). `0` when sold at room temperature.
    required int chilledSurcharge,
  }) = _ReceiptLine;
}

/// One payment, as `sale_payments` stores it: [amount] is what it adds to the
/// sale (INV-10), without the change given back.
@freezed
sealed class ReceiptPayment with _$ReceiptPayment {
  const factory ReceiptPayment({
    required PaymentMethod method,
    required int amount,
  }) = _ReceiptPayment;
}
