import 'dart:async';

import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/logging/app_logger.dart';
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
/// **Every failure reaches the log**, with the code and the context the
/// screen leaves out: the Win32 error, the printer's status bits. The dark bar
/// shows her the ones a print carries; a queue that cannot be read or written
/// is only here (PR #12 review, 3 and 4).
///
/// Started once, by `main()`, after the container is wired.
@lazySingleton
class PrintQueueWorker {
  PrintQueueWorker(
    this._queue,
    this._printer,
    this._logger, {
    @ignoreParam this.retryDelay = _defaultRetryDelay,
  });

  final PrintQueueRepository _queue;
  final PrinterRepository _printer;
  final AppLogger _logger;

  /// How long between automatic attempts at the same print.
  final Duration retryDelay;

  /// "Every few seconds" (decided 2026-12-11).
  static const Duration _defaultRetryDelay = Duration(seconds: 5);

  StreamSubscription<List<PrintJob>>? _subscription;
  bool _draining = false;
  bool _drainAgain = false;

  /// Printed on paper, but the queue could not be told: still pending there.
  /// Never sent again in this run, whoever asks for a drain.
  final Set<int> _printedUnmarked = {};

  /// Readies the queue for this run and starts watching it.
  Future<void> start() async {
    if (await _queue.tidyAtStart() case Error(:final error)) {
      _logger.e('The print queue was not tidied at start', error: error);
    }
    await _subscription?.cancel();
    _subscription = _queue.watchUnprinted().listen(
      (jobs) {
        if (jobs.any((job) => job.status == PrintJobStatus.pending)) {
          unawaited(drain());
        }
      },
      // Not swallowed: the dark bar watches the same queue and says it
      // cannot be read (BR-91). The worker only has nothing to drain.
      onError: (Object error, StackTrace stackTrace) => _logger.e(
        'The print queue cannot be watched',
        error: error,
        stackTrace: stackTrace,
      ),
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
      // An outcome the queue did not record stops the drain: going on would
      // retry the same print with no pause, forever. The next change to the
      // queue starts it again.
      if (!await _send(next)) return;
    }
  }

  /// Sends [queued] and records how it went. `false` when the queue could not
  /// record it.
  Future<bool> _send(QueuedPrint queued) async {
    if (!_printedUnmarked.contains(queued.id)) {
      if (await _printer.send(queued.bytes) case Error(:final error)) {
        _logger.w(
          'Print ${queued.id} failed, attempt ${queued.attempts + 1}',
          error: error,
        );
        return _recorded(
          queued.id,
          await _queue.markAttemptFailed(queued.id, error.message),
        );
      }
    }
    _printedUnmarked.add(queued.id);
    final recorded = _recorded(queued.id, await _queue.markPrinted(queued.id));
    if (recorded) _printedUnmarked.remove(queued.id);
    return recorded;
  }

  bool _recorded(int id, Result<void, AppError> result) {
    if (result case Error(:final error)) {
      _logger.e('The outcome of print $id was not recorded', error: error);
      return false;
    }
    return true;
  }

  /// The next pending print. A queue that cannot be read stops the drain;
  /// the next change to the queue starts it again.
  Future<QueuedPrint?> _nextPending() async {
    switch (await _queue.nextPending()) {
      case Success(:final data):
        return data;
      case Error(:final error):
        _logger.e('The next print could not be read', error: error);
        return null;
    }
  }
}
