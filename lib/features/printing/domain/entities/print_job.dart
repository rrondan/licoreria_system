import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/features/printing/domain/entities/print_job_status.dart';
import 'package:licoreria_system/features/printing/domain/entities/print_job_type.dart';

part 'print_job.freezed.dart';

/// A receipt in the print queue, as the shell's indicator and the queue
/// dialog show it — ADR-0027. The bytes stay in the table; see
/// [QueuedPrint] for the worker's view.
@freezed
sealed class PrintJob with _$PrintJob {
  const factory PrintJob({
    required int id,
    required PrintJobType type,

    /// The sale it prints, and its receipt number, so the dialog can say
    /// "Ticket N° 12". `null` for a print that belongs to no sale.
    required String? saleId,
    required int? receiptNumber,
    required PrintJobStatus status,
    required int attempts,

    /// Why the last attempt failed, in words she can act on (BR-91).
    required String? lastError,
    required int createdAt,
  }) = _PrintJob;

  const PrintJob._();

  /// Automatic attempts before a print waits for her (decided 2026-12-11).
  static const int maxAutomaticAttempts = 3;

  /// The bar shows it: it failed for good, or at least once and is being
  /// retried. A print just queued and not yet tried is not news.
  bool get needsAttention =>
      status == PrintJobStatus.failed ||
      (status == PrintJobStatus.pending && attempts > 0);
}

/// The next print the worker sends: the job and its already-rendered bytes.
@freezed
sealed class QueuedPrint with _$QueuedPrint {
  const factory QueuedPrint({
    required int id,
    required int attempts,
    required List<int> bytes,
  }) = _QueuedPrint;
}
