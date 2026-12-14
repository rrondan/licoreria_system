import 'package:drift/isolate.dart' show DriftRemoteException;
import 'package:drift/native.dart' show SqliteException;
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/error/app_error.dart';

/// The single place that knows drift and translates its failures — ADR-0009.
///
/// **Only the datasource constructs `AppError`.** The repository re-propagates and
/// never reclassifies; the BLoC reads `error.message`. That rule held at 100% in the
/// reference project across 20 methods, and it held for one reason worth copying: the
/// correct path was the convenient one. If translating an exception is tedious, every
/// datasource invents its own variant, so [guard] has to cost less than a `try`.
///
/// Two responsibilities and no more, because the ADR is explicit that this class must
/// stay bounded or become a catch-all:
///
/// 1. Map `SqliteException` to `AppError.persistence`, distinguishing the categories
///    the operator can actually tell apart — a full disk is her problem to fix, a
///    corrupt file is not.
/// 2. Provide the transaction wrapper, guaranteeing rollback *and* translation. Half
///    a recorded sale is corruption of the business's data, so atomicity lives in
///    infrastructure rather than in every use case's discipline.
///
/// **No connectivity checking.** This is the most incompatible part of the inherited
/// base class, which threw a network error *before* attempting to read and with no
/// local fallback. Here the absence of a network is the normal state, and
/// connectivity reappears only in the Phase 6 sync datasource.
///
/// **`on Exception catch` is forbidden in subclasses** (rule 5). Concrete types are
/// caught and delegated here. In the reference project the single `on Exception
/// catch` in the entire codebase sat in the single datasource that never called the
/// centralized mapping — catching too broadly and abandoning the pattern travel
/// together.
abstract class BaseLocalDataSource {
  const BaseLocalDataSource(this.database);

  final AppDatabase database;

  /// Runs [operation], translating any infrastructure failure into an `AppError`.
  ///
  /// The `AppError` is **thrown**, not returned. `BaseRepository.guard` is what
  /// converts it into a `Result`, which keeps this class free of the `Result` type
  /// and the repository free of `SqliteException`.
  ///
  /// The app's database runs in an isolate of its own, and drift wraps what fails
  /// there in a `DriftRemoteException`. The in-memory database of the tests has
  /// none, which is how every message here was once lost in the app (2026-12-13).
  ///
  /// [context] is a short label naming the operation — `'watchProducts'`. It never
  /// reaches the screen; it exists so a log line says which call failed.
  Future<T> guard<T>(Future<T> Function() operation, {String? context}) async {
    try {
      return await operation();
    } on AppError {
      // Already classified, by a nested guard or by a subclass raising a business
      // rule. Reclassifying would be exactly the loss of information ADR-0004
      // rejects.
      rethrow;
    } on SqliteException catch (exception, stackTrace) {
      throw mapSqliteException(
        exception,
        context: _describe(context, stackTrace),
      );
    } on DriftRemoteException catch (exception, stackTrace) {
      final described = _describe(context, stackTrace);
      throw switch (exception.remoteCause) {
        final SqliteException cause => mapSqliteException(
          cause,
          context: described,
        ),
        final cause => AppErrorFactories.unexpected(
          code: cause.runtimeType.toString(),
          context: described,
        ),
      };
    } catch (exception, stackTrace) {
      // The explicit fallback. Not `on Exception`: that would miss an `Error`, and
      // a bug reaching this point still has to arrive somewhere legible rather
      // than escape as an unhandled async failure.
      throw AppErrorFactories.unexpected(
        code: exception.runtimeType.toString(),
        context: _describe(context, stackTrace),
      );
    }
  }

  /// Folds the operation label and the stack trace into `AppError.context`.
  ///
  /// The trace is captured **now** rather than when there is somewhere to send it.
  /// ADR-0020's rotating file logger is not built yet, so today this string is only
  /// read in a debugger — but a stack trace that was never captured cannot be
  /// recovered later, and every failure occurring between now and Phase 0's logger
  /// would have arrived at it with nothing to say. Two characters today against an
  /// unreconstructable gap afterwards.
  ///
  /// `context` never reaches the screen: the UI reads `error.message` (ADR-0002
  /// rule 6), which stays the short Spanish sentence from `AppStrings`.
  static String _describe(String? context, StackTrace stackTrace) {
    final label = context ?? 'unknown operation';
    return '$label\n$stackTrace';
  }

  /// Runs [action] inside a drift transaction, with the same translation.
  ///
  /// The transactional boundary itself is the **repository's** decision (ADR-0024);
  /// this only supplies the mechanism. A use case never opens a transaction, because
  /// that would leave `domain/` knowing the database.
  Future<T> transaction<T>(Future<T> Function() action, {String? context}) =>
      guard(() => database.transaction(action), context: context);

  /// Classifies a SQLite failure.
  ///
  /// This mapping is the most fragile part of the data layer — it depends on
  /// numeric codes — which is exactly why it is one function with its own test
  /// rather than a `catch` in nineteen places.
  ///
  /// SQLite's extended result code packs the primary code into its low byte, so the
  /// primary code decides the family and the extended one refines the constraint
  /// case. Both are read: `resultCode` alone cannot tell a `UNIQUE` violation from
  /// a `FOREIGN KEY` one, and those two need different sentences.
  static AppError mapSqliteException(
    SqliteException exception, {
    String? context,
  }) {
    final code = exception.extendedResultCode.toString();

    return switch (exception.extendedResultCode) {
      // Constraint violations — the family this schema produces on purpose, since
      // eight invariants are row CHECKs and four are partial unique indexes.
      _unique || _primaryKey || _rowId =>
        AppErrorFactories.persistenceDuplicate(code: code, context: context),
      _foreignKey => AppErrorFactories.persistenceMissingReference(
        code: code,
        context: context,
      ),
      _check || _notNull => AppErrorFactories.persistenceRuleViolated(
        code: code,
        context: context,
      ),

      // Everything else is decided by the primary code.
      _ => switch (exception.extendedResultCode & 0xFF) {
        _constraint => AppErrorFactories.persistenceRuleViolated(
          code: code,
          context: context,
        ),
        _full => AppErrorFactories.persistenceDiskFull(
          code: code,
          context: context,
        ),
        _busy || _locked => AppErrorFactories.persistenceBusy(
          code: code,
          context: context,
        ),
        _corrupt || _notADatabase => AppErrorFactories.persistenceCorrupted(
          code: code,
          context: context,
        ),
        _ => AppErrorFactories.persistenceUnexpected(
          code: code,
          context: context,
        ),
      },
    };
  }

  // SQLite result codes. Named rather than inlined because a bare `2067` in a
  // switch is unreadable and, worse, unverifiable.
  static const int _busy = 5;
  static const int _locked = 6;
  static const int _corrupt = 11;
  static const int _full = 13;
  static const int _constraint = 19;
  static const int _notADatabase = 26;

  static const int _foreignKey = 787;
  static const int _notNull = 1299;
  static const int _primaryKey = 1555;
  static const int _unique = 2067;
  static const int _check = 275;
  static const int _rowId = 2579;
}
