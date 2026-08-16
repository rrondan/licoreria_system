import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';

/// A use case that exists only to prove the contract is usable as written.
///
/// No production use case exists in Phase 0 — `catalog` lists and filters, and
/// neither justifies one under ADR-0007 rule 4. This double is what stops the
/// contract from going unexercised until Phase 1.
class _CountUseCase implements UseCase<int, NoParams> {
  @override
  Future<Result<int, AppError>> call(NoParams params) async => const Success(1);
}

void main() {
  group('UseCase', () {
    test('should be invocable as a function when it implements the contract',
        () async {
      // Arrange
      final useCase = _CountUseCase();

      // Act
      final result = await useCase(const NoParams());

      // Assert
      // ADR-0007 rule 2: a single public method, `call`, invoked without naming
      // it. That is what makes generic decorators possible later.
      expect(result, const Success<int, AppError>(1));
    });
  });

  group('NoParams', () {
    test('should compare structurally when two instances are built separately',
        () {
      // Arrange & Act & Assert
      // ADR-0007 rule 3 requires structural equality on Params so that a test can
      // verify a use case was invoked with the exact arguments. Identity would
      // make that verification impossible for the no-argument case.
      expect(const NoParams(), const NoParams());
      expect(const NoParams().hashCode, const NoParams().hashCode);
    });
  });
}
