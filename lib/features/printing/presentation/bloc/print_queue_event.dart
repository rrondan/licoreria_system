part of 'print_queue_bloc.dart';

@freezed
sealed class PrintQueueEvent with _$PrintQueueEvent {
  const factory PrintQueueEvent.opened() = PrintQueueOpened;

  const factory PrintQueueEvent.jobsUpdated(List<PrintJob> jobs) =
      PrintQueueJobsUpdated;

  const factory PrintQueueEvent.loadFailed() = PrintQueueLoadFailed;

  /// "Reintentar": she loaded paper, or plugged the printer in.
  const factory PrintQueueEvent.retryRequested() = PrintQueueRetryRequested;

  /// "Descartar": a receipt nobody needs any more.
  const factory PrintQueueEvent.discardRequested(int id) =
      PrintQueueDiscardRequested;
}
