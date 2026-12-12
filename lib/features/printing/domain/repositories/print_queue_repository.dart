import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/printing/domain/entities/print_job.dart';

/// The persistent print queue — ADR-0027, `print_queue`.
///
/// A receipt is rendered to bytes **once**, when it is queued: a retry hours
/// later prints what the first attempt would have, not what the catalog says
/// by then.
///
/// **A voided sale's ticket is not in it** (decided 2026-12-11): from the
/// moment the sale is voided, nothing here returns it.
abstract interface class PrintQueueRepository {
  /// The prints not printed yet — pending or failed — oldest first.
  /// Re-emits on any change to the queue.
  Stream<List<PrintJob>> watchUnprinted();

  /// Renders sale [saleId]'s receipt and queues it. [change] is printed under
  /// the cash paid; `null` on a [reprint]. Refused for a voided sale.
  Future<Result<void, AppError>> enqueueSaleReceipt({
    required String saleId,
    required int? change,
    required bool reprint,
  });

  /// Renders the closing summary of [sessionId] and queues it (BR-74).
  /// `null` means the latest close. Refused when there is none.
  Future<Result<void, AppError>> enqueueSessionClose({
    required String? sessionId,
    required bool reprint,
  });

  /// The oldest pending print, or `null` with none.
  Future<Result<QueuedPrint?, AppError>> nextPending();

  Future<Result<void, AppError>> markPrinted(int id);

  /// Counts a failed attempt with its [error]. The print turns `failed` once
  /// it has failed [PrintJob.maxAutomaticAttempts] times. From then on it
  /// prints without opening the drawer: only a first attempt does (BR-94).
  Future<Result<void, AppError>> markAttemptFailed(int id, String error);

  /// Every failed print back to pending, its attempts from zero: she loaded
  /// paper, or plugged the printer in.
  Future<Result<void, AppError>> retryFailed();

  /// Takes a print out of the queue for good: a receipt nobody needs any more.
  Future<Result<void, AppError>> discard(int id);

  /// Readies the queue for a new run of the app. What was printed is deleted
  /// — a printed receipt is finished with (`01-data-model.md`, the PK
  /// exception) — and so is a voided sale's. What still waits will print
  /// without opening the drawer (BR-94).
  Future<Result<void, AppError>> tidyAtStart();
}
