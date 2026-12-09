/// The five levels `AppLogger` writes at — ADR-0020 rule 1.
///
/// Ordered so a numeric comparison decides whether a call is filtered out:
/// `LogLevel.info.index <= LogLevel.warning.index` is what `AppLogger` uses to
/// decide a `w()` call is not silenced when the configured floor is `info`.
enum LogLevel {
  verbose,
  debug,
  info,
  warning,
  error;

  /// Parses `AppConfig.logLevel`, falling back to [info] on anything unrecognised
  /// rather than throwing — a typo in `--dart-define=LOG_LEVEL` must not crash
  /// the app before it can log that it happened.
  static LogLevel fromName(String name) => LogLevel.values.firstWhere(
    (level) => level.name == name,
    orElse: () => LogLevel.info,
  );

  /// The single letter written on every line — `v/d/i/w/e`, the shape ADR-0020's
  /// empirical evidence names as worth keeping from the reference project.
  String get letter => name[0].toUpperCase();
}
