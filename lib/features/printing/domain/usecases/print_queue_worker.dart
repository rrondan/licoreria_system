import 'dart:async';

import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/printing/domain/entities/print_job.dart';
import 'package:licoreria_system/features/printing/domain/entities/print_job_status.dart';
import 'package:licoreria_system/features/printing/domain/repositories/print_queue_repository.dart';
import 'package:licoreria_system/features/printing/domain/repositories/printer_repository.dart';
import 'package:meta/meta.dart';

/// Drains the print queue — ADR-0027 step 5.
///
/// It watches the queue and, while anything is pending, sends the oldest to
/// the printer. A failure is counted against that print and retried after
/// [retryDelay]; after [PrintJob.maxAutomaticAttempts] failures the print is
/// `failed` and waits for her (decided 2026-12-11). One print at a time, in
/// the order queued.
///
/// Started once, by `main()`, after the container is wired.
@lazySingleton
class PrintQueueWorker {
  PrintQueueWorker(
    this._queue,
    this._printer, {
    @ignoreParam this.retryDelay = _defaultRetryDelay,
  });

  final PrintQueueRepository _queue;
  final PrinterRepository _printer;

  /// How long between automatic attempts at the same print.
  final Duration retryDelay;

  /// "Every few seconds" (decided 2026-12-11).
  static const Duration _defaultRetryDelay = Duration(seconds: 5);

  StreamSubscription<List<PrintJob>>? _subscription;
  bool _draining = false;
  bool _drainAgain = false;

  /// Clears what was printed before and starts watching the queue.
  Future<void> start() async {
    await _queue.purgePrinted();
    await _subscription?.cancel();
    _subscription = _queue.watchUnprinted().listen(
      (jobs) {
        if (jobs.any((job) => job.status == PrintJobStatus.pending)) {
          unawaited(drain());
        }
      },
      // Not swallowed: the dark bar watches the same queue and says it
      // cannot be read (BR-91). The worker only has nothing to drain.
      onError: (Object _) {},
    );
  }

  /// Stops watching the queue. The app never stops it: it drains for as
  /// long as it runs.
  @visibleForTesting
  Future<void> stop() async {
    await _subscription?.cancel();
    _subscription = null;
  }

  /// Sends every pending print, oldest first, until none is left. A second
  /// call while it runs makes it look once more when it finishes, so a print
  /// queued meanwhile is not left behind.
  Future<void> drain() async {
    if (_draining) {
      _drainAgain = true;
      return;
    }
    _draining = true;
    try {
      do {
        _drainAgain = false;
        await _sendAllPending();
      } while (_drainAgain);
    } finally {
      _draining = false;
    }
  }

  Future<void> _sendAllPending() async {
    while (true) {
      var next = await _nextPending();
      if (next == null) return;
      if (next.attempts > 0) {
        // A retry: give the printer a moment, then read the queue again —
        // she may have discarded it, or retried everything, meanwhile.
        await Future<void>.delayed(retryDelay);
        next = await _nextPending();
        if (next == null) return;
      }
      final recorded = switch (await _printer.send(next.bytes)) {
        Success() => await _queue.markPrinted(next.id),
        Error(:final error) => await _queue.markAttemptFailed(
          next.id,
          error.message,
        ),
      };
      // An outcome the queue did not record stops the drain: going on would
      // print the same receipt again, or retry it with no pause, forever.
      if (recorded is Error) return;
    }
  }

  /// The next pending print. A queue that cannot be read stops the drain;
  /// the next change to the queue starts it again.
  Future<QueuedPrint?> _nextPending() async =>
      switch (await _queue.nextPending()) {
        Success(:final data) => data,
        Error() => null,
      };
}
