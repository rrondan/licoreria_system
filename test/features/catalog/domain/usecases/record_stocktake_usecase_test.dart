import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/record_stocktake_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/user_fixtures.dart';

class _MockCatalogRepository extends Mock implements CatalogRepository {}

void main() {
  late _MockCatalogRepository repository;

  setUp(() {
    repository = _MockCatalogRepository();
    when(() => repository.recordStocktake(any(), any()))
        .thenAnswer((_) async => const Success(4));
  });

  Future<Result<int, AppError>> count(int units) => RecordStocktakeUseCase(
    repository,
    signedInAdmin(),
  )(RecordStocktakeParams(productId: 'p1', countedUnits: units));

  test(
    'BR-113: should refuse the assistant before reaching the repository',
    () async {
      // Act
      final result = await RecordStocktakeUseCase(
        repository,
        signedInAssistant(),
      )(const RecordStocktakeParams(productId: 'p1', countedUnits: 3));

      // Assert
      expect(
        result,
        isA<Error<int, AppError>>().having(
          (e) => e.error.code,
          'code',
          'BR-113',
        ),
      );
      verifyNever(() => repository.recordStocktake(any(), any()));
    },
  );

  test('BR-65: should pass on 0 and 99,999', () async {
    for (final units in [0, 99999]) {
      // Act
      await count(units);

      // Assert
      verify(() => repository.recordStocktake('p1', units)).called(1);
    }
  });

  test('BR-65: should refuse a count below 0 or above 99,999', () async {
    for (final units in [-1, 100000]) {
      // Act
      final result = await count(units);

      // Assert
      expect(
        result,
        isA<Error<int, AppError>>().having(
          (e) => e.error.message,
          'message',
          CatalogStrings.validationCountInvalid,
        ),
      );
    }
    verifyNever(() => repository.recordStocktake(any(), any()));
  });

  test("BR-65: should answer the repository's difference or error", () async {
    // Act & Assert
    expect(
      await count(10),
      isA<Success<int, AppError>>().having((r) => r.data, 'difference', 4),
    );

    // Arrange
    const failure = AppError.business(
      message: 'x',
      code: 'BR-65',
      context: 'recordStocktake',
    );
    when(() => repository.recordStocktake(any(), any()))
        .thenAnswer((_) async => const Error(failure));

    // Act & Assert
    expect(
      await count(10),
      isA<Error<int, AppError>>().having((r) => r.error, 'error', failure),
    );
  });
}
