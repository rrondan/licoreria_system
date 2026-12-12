import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';

const AppError _failure = AppError.business(
  message: 'stock insuficiente',
  code: 'BR-23',
  context: null,
);

void main() {
  group('Result', () {
    test('should be exhaustively matchable when switched over', () {
      // Arrange
      const Result<int, AppError> success = Success(7);
      const Result<int, AppError> failure = Error(_failure);

      // Act
      String describe(Result<int, AppError> result) => switch (result) {
        Success(:final data) => 'ok $data',
        Error(:final error) => 'ko ${error.message}',
      };

      // Assert
      expect(describe(success), 'ok 7');
      expect(describe(failure), 'ko stock insuficiente');
    });

    test(
      'should compare structurally when two results carry the same value',
      () {
        // Arrange & Act & Assert
        // Tests assert on whole results, so identity equality would make every
        // expectation fail for the wrong reason.
        expect(
          const Success<int, AppError>(7),
          const Success<int, AppError>(7),
        );
        expect(
          const Error<int, AppError>(_failure),
          const Error<int, AppError>(_failure),
        );
        expect(
          const Success<int, AppError>(7),
          isNot(const Success<int, AppError>(8)),
        );
      },
    );
  });

  group('dataOrNull and errorOrNull', () {
    test('should expose only the branch that is present', () {
      // Arrange
      const Result<int, AppError> success = Success(7);
      const Result<int, AppError> failure = Error(_failure);

      // Act & Assert
      expect(success.dataOrNull, 7);
      expect(success.errorOrNull, isNull);
      expect(failure.dataOrNull, isNull);
      expect(failure.errorOrNull, _failure);
    });
  });

  group('map', () {
    test('should transform the value when the result is a success', () {
      // Arrange
      const Result<int, AppError> result = Success(450);

      // Act
      final mapped = result.map((data) => data ~/ 100);

      // Assert
      expect(mapped, const Success<int, AppError>(4));
    });

    test('should leave the failure untouched when the result is an error', () {
      // Arrange
      const Result<int, AppError> result = Error(_failure);

      // Act
      final mapped = result.map((data) => data * 2);

      // Assert
      expect(mapped, const Error<int, AppError>(_failure));
    });
  });

  group('mapError', () {
    test('should transform the failure when the result is an error', () {
      // Arrange
      const Result<int, AppError> result = Error(_failure);

      // Act
      final mapped = result.mapError(
        (error) => AppError.business(
          message: error.message,
          code: error.code,
          context: 'cart',
        ),
      );

      // Assert
      expect(mapped.errorOrNull?.context, 'cart');
    });

    test('should leave the value untouched when the result is a success', () {
      // Arrange
      const Result<int, AppError> result = Success(7);

      // Act
      final mapped = result.mapError((error) => error);

      // Assert
      expect(mapped, const Success<int, AppError>(7));
    });
  });

  group('flatMap', () {
    test('should chain without nesting when both steps succeed', () {
      // Arrange
      const Result<int, AppError> result = Success(450);

      // Act
      final chained = result.flatMap<String>(
        (data) => Success('S/ ${data / 100}'),
      );

      // Assert
      expect(chained, const Success<String, AppError>('S/ 4.5'));
    });

    test('should short-circuit when the first step failed', () {
      // Arrange
      const Result<int, AppError> result = Error(_failure);
      var chainRan = false;

      // Act
      final chained = result.flatMap<String>((data) {
        chainRan = true;
        return const Success('unreachable');
      });

      // Assert
      expect(chainRan, isFalse);
      expect(chained, const Error<String, AppError>(_failure));
    });
  });

  group('fold and getOrElse', () {
    test('should collapse both branches into one value', () {
      // Arrange
      const Result<int, AppError> success = Success(7);
      const Result<int, AppError> failure = Error(_failure);

      // Act & Assert
      expect(success.fold((d) => 'ok', (e) => 'ko'), 'ok');
      expect(failure.fold((d) => 'ok', (e) => 'ko'), 'ko');
      expect(success.getOrElse((error) => 0), 7);
      expect(failure.getOrElse((error) => 0), 0);
    });
  });

  group('ResultFutureExtensions', () {
    test(
      'should map asynchronously when the awaited result is a success',
      () async {
        // Arrange
        Future<Result<int, AppError>> operation() async => const Success(450);

        // Act
        final mapped = await operation().mapAsync((data) async => data ~/ 100);

        // Assert
        expect(mapped, const Success<int, AppError>(4));
      },
    );

    test(
      'should short-circuit asynchronously when the awaited result failed',
      () async {
        // Arrange
        Future<Result<int, AppError>> operation() async =>
            const Error(_failure);
        var chainRan = false;

        // Act
        final chained = await operation().flatMapAsync<String>((data) async {
          chainRan = true;
          return const Success('unreachable');
        });

        // Assert
        expect(chainRan, isFalse);
        expect(chained, const Error<String, AppError>(_failure));
      },
    );
  });
}
