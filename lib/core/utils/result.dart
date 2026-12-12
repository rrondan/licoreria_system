import 'dart:async';

import 'package:licoreria_system/core/error/app_error.dart';

/// The failure channel — ADR-0003.
///
/// In this system most failures are **expected and actionable**, not exceptional:
/// out of paper, insufficient stock, a uniqueness violation while recording a sale,
/// the session already closed. Travelling as exceptions, none of them would appear
/// in a signature, and Dart has no checked exceptions to force handling them.
///
/// `E extends AppError` is the load-bearing part: the bound is what stops an error
/// foreign to the taxonomy from leaking through at compile time.
///
/// **Reactive reads do not travel this channel.** They return a bare `Stream<T>`
/// and `Stream<Result<T, E>>` does not exist (ADR-0022): a read failing against
/// local SQLite is a bug, and wrapping it would force the UI to handle a branch
/// that never happens.
///
/// Consumed with exhaustive pattern matching, which is the whole point:
///
/// ```dart
/// switch (result) {
///   case Success(:final data): showProducts(data);
///   case Error(:final error):  showMessage(error.message);
/// }
/// ```
///
/// Note that [Error] shadows `dart:core`'s `Error` inside files that import this
/// one. The names come from ADR-0003, which chose them over `Left`/`Right`
/// precisely because they read without translation; the shadowing is the cost.
///
/// The combinators below have no production call site in Phase 0 and stay anyway:
/// they are the public surface of an algebraic type, which **ADR-0034** excepts from
/// ADR-0004's rule against declarations with no consumer. All eight are covered by
/// `test/core/utils/result_test.dart`.
sealed class Result<T, E extends AppError> {
  const Result();

  /// The value, or `null` if this is an [Error]. For call sites that genuinely
  /// have nothing to do with the failure.
  T? get dataOrNull => switch (this) {
    Success<T, E>(:final data) => data,
    Error<T, E>() => null,
  };

  /// The failure, or `null` if this is a [Success].
  E? get errorOrNull => switch (this) {
    Success<T, E>() => null,
    Error<T, E>(:final error) => error,
  };

  /// Transforms the value, leaving a failure untouched.
  Result<R, E> map<R>(R Function(T data) transform) => switch (this) {
    Success<T, E>(:final data) => Success<R, E>(transform(data)),
    Error<T, E>(:final error) => Error<R, E>(error),
  };

  /// Transforms the failure, leaving a value untouched.
  ///
  /// Note this is **not** a licence for repositories to reclassify: ADR-0006 rule 4
  /// says they re-propagate. Its consumer is the use case layer, which may enrich a
  /// failure with domain context before it reaches the BLoC.
  Result<T, E> mapError(E Function(E error) transform) => switch (this) {
    Success<T, E>(:final data) => Success<T, E>(data),
    Error<T, E>(:final error) => Error<T, E>(transform(error)),
  };

  /// Chains an operation that can itself fail, without nesting the results.
  Result<R, E> flatMap<R>(Result<R, E> Function(T data) transform) =>
      switch (this) {
        Success<T, E>(:final data) => transform(data),
        Error<T, E>(:final error) => Error<R, E>(error),
      };

  /// Collapses both branches into one value.
  R fold<R>(R Function(T data) onSuccess, R Function(E error) onError) =>
      switch (this) {
        Success<T, E>(:final data) => onSuccess(data),
        Error<T, E>(:final error) => onError(error),
      };

  /// The value, or one derived from the failure.
  T getOrElse(T Function(E error) orElse) => switch (this) {
    Success<T, E>(:final data) => data,
    Error<T, E>(:final error) => orElse(error),
  };
}

/// The operation produced a value.
///
/// Equality is hand-written here, which the entity rule of `CLAUDE.md` forbids —
/// that rule governs `domain/entities/`, and `Result` is neither an entity nor a
/// row. Freezed cannot express this shape anyway: a sealed generic with a bounded
/// second parameter is what ADR-0003 specifies, and the two fields being compared
/// are visible in full three lines below.
final class Success<T, E extends AppError> extends Result<T, E> {
  const Success(this.data);

  final T data;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is Success<T, E> && other.data == data;

  @override
  int get hashCode => Object.hash(Success, data);

  @override
  String toString() => 'Success($data)';
}

/// The operation failed with an error from the taxonomy.
final class Error<T, E extends AppError> extends Result<T, E> {
  const Error(this.error);

  final E error;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is Error<T, E> && other.error == error;

  @override
  int get hashCode => Object.hash(Error, error);

  @override
  String toString() => 'Error($error)';
}

/// Asynchronous counterparts, so a chain of awaited calls does not have to be
/// unwrapped at every step.
extension ResultFutureExtensions<T, E extends AppError>
    on Future<Result<T, E>> {
  Future<Result<R, E>> mapAsync<R>(
    FutureOr<R> Function(T data) transform,
  ) async {
    final result = await this;
    return switch (result) {
      Success<T, E>(:final data) => Success<R, E>(await transform(data)),
      Error<T, E>(:final error) => Error<R, E>(error),
    };
  }

  Future<Result<R, E>> flatMapAsync<R>(
    FutureOr<Result<R, E>> Function(T data) transform,
  ) async {
    final result = await this;
    return switch (result) {
      Success<T, E>(:final data) => await transform(data),
      Error<T, E>(:final error) => Error<R, E>(error),
    };
  }
}
