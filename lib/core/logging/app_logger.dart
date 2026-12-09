// ignore_for_file: prefer_initializing_formals
// Named parameters cannot be initializing formals to a private field: `this.
// _directory` would force every caller outside this file to write the
// argument name with its leading underscore, which is not accessible across
// library boundaries. The explicit assignments below are the correct form.
//
// ignore_for_file: avoid_slow_async_io
// Deliberate: this class exists specifically so a slow disk never blocks the
// UI thread (ADR-0020's accepted cost), which is what the async `dart:io`
// methods this lint steers away from are here to avoid.

import 'dart:async';
import 'dart:io';

import 'package:licoreria_system/core/logging/log_level.dart';
import 'package:meta/meta.dart';

/// The single technical log — ADR-0020, rules 1-4, 6 and 8.
///
/// **Not a no-op in release** (rule 2): every call at or above [minLevel] is
/// written to a rotating file in the visible data folder, so an incident on the
/// store's PC leaves something to read. `analysis_options.yaml` escalates
/// `avoid_print` to an error for exactly this file — the destination is the log,
/// never the console.
///
/// Rule 5, the separate business operations log, is explicitly deferred to Phase
/// 2 by the ADR itself: nothing has been sold yet, so there is nothing for it to
/// describe. Rule 7, a persistent UI channel for `AppError.hardware` and
/// `AppError.business`, has no caller yet either — no hardware exists before
/// Phase 2 — and is left for whichever phase first produces one of those errors.
///
/// Writes are queued and never awaited by a call site (`w`/`e`/... return
/// `void`): the negative cost ADR-0020 accepts openly is that a badly
/// implemented log can block the UI, so a slow disk must never stall a sale.
class AppLogger {
  AppLogger({
    required Directory directory,
    LogLevel minLevel = LogLevel.info,
    int maxFileBytes = _defaultMaxFileBytes,
    int retainedFiles = _defaultRetainedFiles,
    // Overridable so a test can capture what a broken log reports without
    // needing to intercept the real OS `stderr` stream. Defaults to it.
    void Function(String message)? onWriteFailure,
  }) : _directory = directory,
       _minLevel = minLevel,
       _maxFileBytes = maxFileBytes,
       _retainedFiles = retainedFiles,
       _onWriteFailure = onWriteFailure ?? _defaultOnWriteFailure;

  static const int _defaultMaxFileBytes = 1024 * 1024; // 1 MiB
  static const int _defaultRetainedFiles = 5;
  static const String fileName = 'app.log';

  static void _defaultOnWriteFailure(String message) => stderr.writeln(message);

  final Directory _directory;
  final LogLevel _minLevel;
  final int _maxFileBytes;
  final int _retainedFiles;
  final void Function(String message) _onWriteFailure;

  /// Serializes writes so rotation and an append from a concurrent call never
  /// interleave into a corrupt line.
  Future<void> _writeQueue = Future<void>.value();

  /// Completes once every write queued so far has reached the disk and its
  /// file handle is closed — failed writes included, since those are caught.
  ///
  /// For tests only: call sites never await a log (see the class doc). The
  /// tests used to sleep a fixed 50 ms instead, which on Windows was
  /// sometimes too short — a read saw a half-written file, or `tearDown`
  /// could not delete a file still held open (W4, 2026-12-08).
  @visibleForTesting
  Future<void> get pendingWrites => _writeQueue;

  void v(String message) => _log(LogLevel.verbose, message);

  void d(String message) => _log(LogLevel.debug, message);

  void i(String message) => _log(LogLevel.info, message);

  void w(String message, {Object? error, StackTrace? stackTrace}) =>
      _log(LogLevel.warning, message, error: error, stackTrace: stackTrace);

  void e(String message, {Object? error, StackTrace? stackTrace}) =>
      _log(LogLevel.error, message, error: error, stackTrace: stackTrace);

  void _log(
    LogLevel level,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    if (level.index < _minLevel.index) return;
    unawaited(_append(_format(level, message, error, stackTrace)));
  }

  Future<void> _append(String line) {
    _writeQueue = _writeQueue
        .then((_) => _appendLocked(line))
        .catchError((Object error, StackTrace stackTrace) {
          // Caught, not propagated — a failed write must not crash the app
          // that exists to diagnose crashes. Not silenced either:
          // `_onWriteFailure` is the one channel left once the file itself
          // is the thing failing, defaulting to `stderr` — the same last
          // resort `main.dart` falls back to for an error that arrives
          // before this class is even constructed. `avoid_print` targets
          // `print()` specifically; `stderr.writeln` is unaffected and is
          // not the console output that rule exists to keep out.
          _onWriteFailure(
            'AppLogger failed to write "$fileName": $error\n$stackTrace',
          );
        });
    return _writeQueue;
  }

  Future<void> _appendLocked(String line) async {
    final file = File(
      '${_directory.path}${Platform.pathSeparator}$fileName',
    );
    if (await file.exists() && await file.length() >= _maxFileBytes) {
      await _rotate(file);
    }
    await file.writeAsString('$line\n', mode: FileMode.append, flush: true);
  }

  /// Shifts `app.log.1..N-2` up by one, drops what would become the `N`th file,
  /// and moves the current file to `app.log.1` — retaining exactly
  /// [_retainedFiles] files in total, current one included.
  Future<void> _rotate(File file) async {
    if (_retainedFiles < 2) {
      if (await file.exists()) await file.delete();
      return;
    }

    final oldest = File('${file.path}.${_retainedFiles - 1}');
    if (await oldest.exists()) {
      await oldest.delete();
    }
    for (var index = _retainedFiles - 2; index >= 1; index--) {
      final source = File('${file.path}.$index');
      if (await source.exists()) {
        await source.rename('${file.path}.${index + 1}');
      }
    }
    await file.rename('${file.path}.1');
  }

  String _format(
    LogLevel level,
    String message,
    Object? error,
    StackTrace? stackTrace,
  ) {
    final timestamp = DateTime.now().toUtc().toIso8601String();
    final buffer = StringBuffer('$timestamp ${level.letter} $message');
    if (error != null) buffer.write(' — $error');
    if (stackTrace != null) buffer.write('\n$stackTrace');
    return buffer.toString();
  }
}
