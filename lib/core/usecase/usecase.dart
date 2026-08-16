import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';

part 'usecase.freezed.dart';

/// The single use case contract — ADR-0007.
///
/// The reference project declared this same contract and then **8 of its 24 use
/// cases ignored it**, using named arguments with their own signatures. A contract
/// that admits exceptions is not a contract: it cannot be decorated, it cannot be
/// treated uniformly, and its only effect is a false sense of uniformity. Here it
/// is required without exception.
///
/// The rule that matters more than the shape is ADR-0007 **rule 4**: a use case has
/// to justify its existence by validating, orchestrating or applying a business
/// rule. A body that reads `return _repository.x(params.y)` **is not a use case** —
/// the BLoC uses the repository directly. That is also prohibition 8 of
/// `CLAUDE.md`.
///
/// Which is why Phase 0 declares this contract and implements nothing against it:
/// `catalog` lists and filters, and neither operation has a rule to apply. The
/// first real use cases arrive with Phase 1's write path.
abstract class UseCase<R, Params> {
  /// Invocable as a function: `await recordSale(params)`.
  Future<Result<R, AppError>> call(Params params);
}

/// The parameter type for an operation that takes none — ADR-0007, rule 3.
///
/// Freezed rather than the plain `const NoParams()` the ADR sketches, because rule 3
/// also requires `Params` to have structural equality: `verify(() => useCase(const
/// NoParams()))` has to be able to match the argument, and identity would not.
@freezed
sealed class NoParams with _$NoParams {
  const factory NoParams() = _NoParams;
}
