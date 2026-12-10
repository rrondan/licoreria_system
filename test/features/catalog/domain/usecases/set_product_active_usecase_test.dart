import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/set_product_active_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/user_fixtures.dart';

class _MockCatalogRepository extends Mock implements CatalogRepository {}

void main() {
  late _MockCatalogRepository repository;

  setUp(() => repository = _MockCatalogRepository());

  const params = SetProductActiveParams(productId: 'p1', isActive: false);

  test('should deactivate the product for the administrator', () async {
    // Arrange
    when(() => repository.setProductActive('p1', isActive: false))
        .thenAnswer((_) async => const Success(null));

    // Act
    final result = await SetProductActiveUseCase(repository, signedInAdmin())(
      params,
    );

    // Assert
    expect(result, isA<Success<void, AppError>>());
    verify(() => repository.setProductActive('p1', isActive: false)).called(1);
  });

  test(
    'BR-113: should refuse the assistant before reaching the repository',
    () async {
      // Act
      final result = await SetProductActiveUseCase(
        repository,
        signedInAssistant(),
      )(params);

      // Assert
      expect(
        result,
        isA<Error<void, AppError>>().having(
          (e) => e.error.code,
          'code',
          'BR-113',
        ),
      );
      verifyNever(
        () => repository.setProductActive(
          any(),
          isActive: any(named: 'isActive'),
        ),
      );
    },
  );
}
