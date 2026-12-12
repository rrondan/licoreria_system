import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/logging/app_logger.dart';
import 'package:licoreria_system/core/printing/receipt_printing.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/printing/domain/repositories/print_queue_repository.dart';

/// The printing feature's side of [ReceiptPrinting]: the sales and cash
/// features ask, this queues.
@LazySingleton(as: ReceiptPrinting)
class ReceiptPrintingService implements ReceiptPrinting {
  const ReceiptPrintingService(this._queue, this._logger);

  final PrintQueueRepository _queue;
  final AppLogger _logger;

  /// A receipt that could not be queued is written to the log, and the sale
  /// stands (prohibition 10): she can reprint it from Ventas.
  @override
  Future<void> printSale(String saleId, {required int change}) async {
    final result = await _queue.enqueueSaleReceipt(
      saleId: saleId,
      change: change,
      reprint: false,
    );
    if (result case Error(:final error)) {
      _logger.e('The receipt of sale $saleId was not queued', error: error);
    }
  }

  @override
  Future<Result<void, AppError>> reprintSale(String saleId) =>
      _queue.enqueueSaleReceipt(saleId: saleId, change: null, reprint: true);

  /// The close stands whatever happens here: she can print it again from Caja.
  @override
  Future<void> printSessionClose(String sessionId) async {
    final result = await _queue.enqueueSessionClose(
      sessionId: sessionId,
      reprint: false,
    );
    if (result case Error(:final error)) {
      _logger.e('The close of session $sessionId was not queued', error: error);
    }
  }

  @override
  Future<Result<void, AppError>> reprintLastClose() =>
      _queue.enqueueSessionClose(sessionId: null, reprint: true);
}
