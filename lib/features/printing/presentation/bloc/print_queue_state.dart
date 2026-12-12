part of 'print_queue_bloc.dart';

@freezed
sealed class PrintQueueState with _$PrintQueueState {
  const PrintQueueState._();

  const factory PrintQueueState.loading() = PrintQueueLoading;

  const factory PrintQueueState.failed(String message) = PrintQueueFailed;

  const factory PrintQueueState.ready({
    /// Pending and failed, oldest first.
    required List<PrintJob> jobs,

    /// A retry or discard the queue did not take.
    String? errorMessage,
  }) = PrintQueueReady;

  /// The prints she has to know about: failed, or failing and being retried.
  /// One merely waiting its turn is not news.
  List<PrintJob> get needingAttention => switch (this) {
    PrintQueueReady(:final jobs) => [
      for (final job in jobs)
        if (job.needsAttention) job,
    ],
    _ => const [],
  };
}
