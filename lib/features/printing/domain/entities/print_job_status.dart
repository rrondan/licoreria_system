/// Where a queued print stands — `print_queue.status`.
enum PrintJobStatus {
  /// Waiting for the worker, or between automatic retries.
  pending,

  /// Sent to the printer. Purged when the app starts.
  printed,

  /// Failed [PrintJob.maxAutomaticAttempts] times; waits for her to retry it
  /// by hand (decided 2026-12-11).
  failed,
}
