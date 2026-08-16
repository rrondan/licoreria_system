import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';

part 'app_error.freezed.dart';

/// The project's failure taxonomy — ADR-0004.
///
/// Six variants and no others. Three of the reference project's five (`network`,
/// `server`, `auth`) were removed rather than repurposed: they are unreachable in a
/// system with no backend and no remote authentication, and keeping them would have
/// meant mapping SQLite failures onto HTTP vocabulary.
///
/// The boundary between the two that are easy to confuse, spelled out in ADR-0004's
/// consequences: **`validation` is about the shape of the data, `business` is about
/// the state of the system.** A price typed as "abc" is `validation`; selling with
/// the cash session closed is `business`.
///
/// Construction rules, all three inherited from the reference project where they
/// measured at 100% compliance:
///
/// 1. Only the **datasource** constructs infrastructure errors, through
///    `BaseLocalDataSource` (ADR-0009). The repository re-propagates and never
///    reclassifies.
/// 2. Use cases may construct `validation` and `business`: those are the only
///    errors born of the domain rather than of infrastructure (ADR-0007, rule 5).
/// 3. The UI receives `error.message`, never the `AppError` itself (ADR-0002,
///    rule 6).
///
/// There are deliberately **no type-check helpers** (`isPersistenceError` and
/// friends). ADR-0004 forbids declaring them without a real consumer, because the
/// reference project's three such getters were never called from anywhere.
///
/// The six variants themselves are a different matter: `hardware` and `sync` have no
/// producer until phases 2 and 6 and stay regardless, because they are the public
/// surface of an algebraic type — **ADR-0034** excepts that from the same rule.
///
/// **`implements Exception`** because an `AppError` is thrown: `BaseLocalDataSource`
/// classifies a `SqliteException` and throws the result, and `BaseRepository` catches
/// it with the `on AppError catch (e) => Error(e)` that ADR-0006 rule 4 prescribes
/// literally. Dart lets you throw any object, so this is not required to make that
/// work — it is here because a type that exists to be thrown should say so, and
/// because `only_throw_errors` is switched on and is right to be.
///
/// It is worth noting against ADR-0003, which records that the reference project
/// carried an unreachable `if (error is AppError) rethrow` precisely *because* its
/// `AppError` did not implement `Exception`. That observation stays true about that
/// codebase; here the hole is closed rather than documented.
@freezed
sealed class AppError with _$AppError implements Exception {
  /// SQLite failed: constraint violated, disk full, database locked, corruption.
  const factory AppError.persistence({
    required String message,
    required String? code,
    required String? context,
  }) = PersistenceError;

  /// A peripheral failed: printer out of paper, cover open, disconnected; scanner
  /// not responding. Actionable by the operator, so it needs a persistent UI
  /// channel rather than a toast (ADR-0020, rule 7).
  const factory AppError.hardware({
    required String message,
    required String? code,
    required String? context,
  }) = HardwareError;

  /// The input data has the wrong shape.
  const factory AppError.validation({
    required String message,
    required String? code,
    required String? context,
  }) = ValidationError;

  /// A business rule was violated by the state of the system.
  const factory AppError.business({
    required String message,
    required String? code,
    required String? context,
  }) = BusinessError;

  /// Phase 6 only: failure or conflict while syncing with Supabase.
  ///
  /// Defined before phase 6 exists, and deliberately so: adding a variant later
  /// means touching every exhaustive `switch` in the codebase. Its metadata gets
  /// refined then, without the taxonomy changing.
  const factory AppError.sync({
    required String message,
    required String? code,
    required String? context,
  }) = SyncError;

  /// An unexpected client-side exception. A bug, not a condition.
  const factory AppError.unknown({
    required String message,
    required String? code,
    required String? context,
  }) = UnknownError;
}

/// Centralized factories — ADR-0004, rule 2.
///
/// They exist so that constructing the right error is more convenient than
/// inventing one at the call site. Only the ones with a real consumer today are
/// declared; the `hardware` and `sync` families arrive with phases 2 and 6.
///
/// `context` is a `String?` rather than a map on purpose: a map field would give
/// `AppError` identity-based equality on that field, and a plain string carries
/// everything a log line needs.
extension AppErrorFactories on AppError {
  /// A `UNIQUE` constraint rejected the write.
  ///
  /// In this schema that is almost always one of the partial unique indexes that
  /// implement INV-01, INV-03, INV-04 or INV-15, so the message points at the
  /// duplicate rather than at the database.
  static AppError persistenceDuplicate({String? code, String? context}) =>
      AppError.persistence(
        message: AppStrings.persistenceDuplicate,
        code: code,
        context: context,
      );

  /// A `FOREIGN KEY` constraint rejected the write.
  static AppError persistenceMissingReference({String? code, String? context}) =>
      AppError.persistence(
        message: AppStrings.persistenceMissingReference,
        code: code,
        context: context,
      );

  /// A row `CHECK` rejected the write — one of the eight invariants verified by
  /// constraint in `docs/domain/04-invariants.md`.
  static AppError persistenceRuleViolated({String? code, String? context}) =>
      AppError.persistence(
        message: AppStrings.persistenceRuleViolated,
        code: code,
        context: context,
      );

  /// The disk is full. Distinguished from the rest because it is the one
  /// persistence failure the shopkeeper can fix herself.
  static AppError persistenceDiskFull({String? code, String? context}) =>
      AppError.persistence(
        message: AppStrings.persistenceDiskFull,
        code: code,
        context: context,
      );

  /// The database is locked or busy. Transient: retrying is the right advice.
  static AppError persistenceBusy({String? code, String? context}) =>
      AppError.persistence(
        message: AppStrings.persistenceBusy,
        code: code,
        context: context,
      );

  /// The database file is corrupt or not a database. The only message that tells
  /// her to stop using the system, because continuing writes over the evidence.
  static AppError persistenceCorrupted({String? code, String? context}) =>
      AppError.persistence(
        message: AppStrings.persistenceCorrupted,
        code: code,
        context: context,
      );

  /// Any other SQLite failure. Explicit fallback, never a silent one.
  static AppError persistenceUnexpected({String? code, String? context}) =>
      AppError.persistence(
        message: AppStrings.persistenceUnexpected,
        code: code,
        context: context,
      );

  /// Anything that is not a database failure and reached the mapping anyway.
  static AppError unexpected({String? code, String? context}) =>
      AppError.unknown(
        message: AppStrings.unknownFailure,
        code: code,
        context: context,
      );
}
