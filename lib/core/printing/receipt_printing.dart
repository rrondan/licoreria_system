import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';

/// Printing a sale's receipt, as the sales feature asks for it — ADR-0027.
///
/// **Why this sits in `core/`.** The sales feature records the sale and the
/// printing feature owns the queue, and a feature never imports another
/// (CLAUDE.md, Architecture). Sales depends on this contract; printing
/// implements it, and the container wires the two. Same answer as
/// `CurrentUser`.
///
/// Neither method prints. Each renders the receipt once and puts it in the
/// queue; a worker sends it to the printer, with retries (ADR-0027), so a
/// printer out of paper never holds up a sale (prohibition 10, BR-90).
abstract interface class ReceiptPrinting {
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
}
