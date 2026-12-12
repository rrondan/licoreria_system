import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';

/// Printing a sale's receipt and a session's closing summary, as the sales and
/// cash features ask for them — ADR-0027, BR-74.
///
/// **Why this sits in `core/`.** The sales feature records the sale and the
/// printing feature owns the queue, and a feature never imports another
/// (CLAUDE.md, Architecture). Sales and cash depend on this contract; printing
/// implements it, and the container wires them. Same answer as `CurrentUser`.
///
/// No method prints. Each renders its paper once and puts it in the queue; a
/// worker sends it to the printer, with retries (ADR-0027), so a printer out
/// of paper never holds up a sale or a close (prohibition 10, BR-90).
abstract interface class ReceiptPrinting {
  /// How long a reprint button stays off once its paper is queued. Queueing
  /// takes milliseconds, so without it the second press of a double click
  /// prints another copy (PR #13 review, suggestion 7).
  static const Duration reprintPause = Duration(seconds: 2);

  /// Queues the receipt of the sale just recorded. [change] is what she gave
  /// back from the cash, known only at checkout (BR-22 does not persist it);
  /// the receipt prints it under the cash paid.
  ///
  /// It never fails the sale: a failure to queue is logged, and the sale
  /// stands. Called without waiting for it.
  Future<void> printSale(String saleId, {required int change});

  /// Queues the receipt of a recorded sale again, marked as a reprint — from
  /// the Ventas tab (ADR-0027: "any receipt can be reprinted"). The change is
  /// not printed: it was never stored.
  Future<Result<void, AppError>> reprintSale(String saleId);

  /// Queues the closing summary of session [sessionId], just closed (BR-74).
  ///
  /// As [printSale], it never fails the close, which is already stored: a
  /// failure to queue is logged, and [reprintLastClose] prints it later.
  Future<void> printSessionClose(String sessionId);

  /// Queues the latest closing summary again, marked as a reprint — from Caja,
  /// with no session open (decided 2026-12-11).
  Future<Result<void, AppError>> reprintLastClose();
}
