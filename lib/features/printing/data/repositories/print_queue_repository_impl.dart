import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/repositories/base_repository.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/printing/data/datasources/closing_summary_local_data_source.dart';
import 'package:licoreria_system/features/printing/data/datasources/print_queue_local_data_source.dart';
import 'package:licoreria_system/features/printing/data/renderers/esc_pos_receipt_renderer.dart';
import 'package:licoreria_system/features/printing/domain/entities/print_job.dart';
import 'package:licoreria_system/features/printing/domain/entities/print_job_type.dart';
import 'package:licoreria_system/features/printing/domain/repositories/print_queue_repository.dart';

@LazySingleton(as: PrintQueueRepository)
class PrintQueueRepositoryImpl extends BaseRepository
    implements PrintQueueRepository {
  const PrintQueueRepositoryImpl(this._local, this._closes, this._renderer);

  final PrintQueueLocalDataSource _local;
  final ClosingSummaryLocalDataSource _closes;
  final EscPosReceiptRenderer _renderer;

  @override
  Stream<List<PrintJob>> watchUnprinted() =>
      distinctList(_local.watchUnprinted());

  @override
  Future<Result<void, AppError>> enqueueSaleReceipt({
    required String saleId,
    required int? change,
    required bool reprint,
  }) => guard(() async {
    final receipt = await _local.readReceipt(
      saleId: saleId,
      change: change,
      reprint: reprint,
    );
    await _local.insert(
      type: reprint ? PrintJobType.reprint : PrintJobType.saleReceipt,
      saleId: saleId,
      bytes: _renderer.render(receipt),
    );
  });

  @override
  Future<Result<void, AppError>> enqueueSessionClose({
    required String? sessionId,
    required bool reprint,
  }) => guard(() async {
    final summary = await _closes.read(sessionId: sessionId, reprint: reprint);
    await _local.insert(
      type: PrintJobType.sessionClose,
      saleId: null,
      bytes: _renderer.renderClosingSummary(summary),
    );
  });

  @override
  Future<Result<QueuedPrint?, AppError>> nextPending() =>
      guard(_local.nextPending);

  @override
  Future<Result<void, AppError>> markPrinted(int id) =>
      guard(() => _local.markPrinted(id));

  @override
  Future<Result<void, AppError>> markAttemptFailed(int id, String error) =>
      guard(() => _local.markAttemptFailed(id, error));

  @override
  Future<Result<void, AppError>> retryFailed() => guard(_local.retryFailed);

  @override
  Future<Result<void, AppError>> discard(int id) =>
      guard(() => _local.discard(id));

  @override
  Future<Result<void, AppError>> tidyAtStart() => guard(_local.tidyAtStart);
}
