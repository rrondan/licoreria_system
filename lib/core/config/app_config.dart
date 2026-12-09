/// Typed build-time configuration — ADR-0014, **minimal form**.
///
/// Phase 1 needs exactly one thing from that ADR: rule 3, a log level configurable
/// without recompiling, so `AppLogger` (ADR-0020) is not born with its level fixed
/// in source. The rest of ADR-0014 — two environments, `.env` files,
/// `flutter_dotenv`, dev/prod database separation — has no consumer yet: nothing
/// in Phase 1 needs to tell a development database apart from a production one,
/// because there is no production install until Phase 3. Deferred there rather
/// than built speculatively; see `docs/plan/status.md`.
///
/// `String.fromEnvironment` reads at **build time**, the same mechanism
/// `database_opener.dart` already uses for `--dart-define=SEED`. A release build
/// compiled without `LOG_LEVEL` cannot be talked into a different level at
/// runtime — raising it to diagnose an incident means rebuilding with the flag.
abstract final class AppConfig {
  /// `--dart-define=LOG_LEVEL=verbose|debug|info|warning|error`. `info` unless
  /// overridden, in every build — ADR-0020 rule 2 rejects a level that goes
  /// silent in release, and a build-time default is not that: it can still be
  /// raised without shipping a new version.
  static const String logLevel = String.fromEnvironment(
    'LOG_LEVEL',
    defaultValue: 'info',
  );
}
