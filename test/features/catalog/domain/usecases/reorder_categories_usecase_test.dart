import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/reorder_categories_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/user_fixtures.dart';

class _MockCatalogRepository extends Mock implements CatalogRepository {}

void main() {
  late _MockCatalogRepository repository;

  setUp(() {
    repository = _MockCatalogRepository();
    when(() => repository.reorderCategories(any()))
        .thenAnswer((_) async => const Success(null));
  });

  const params = ReorderCategoriesParams(orderedIds: ['c2', 'c1']);

  test('should save the order for the administrator', () async {
    // Act
    await ReorderCategoriesUseCase(repository, signedInAdmin())(params);

    // Assert
    verify(() => repository.reorderCategories(['c2', 'c1'])).called(1);
  });

  test('BR-113: should refuse the assistant', () async {
    // Act
    final result = await ReorderCategoriesUseCase(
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
    verifyNever(() => repository.reorderCategories(any()));
  });
}
