import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/category.dart';
import 'package:licoreria_system/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/create_category_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/catalog_fixtures.dart';
import '../../../../support/user_fixtures.dart';

class _MockCatalogRepository extends Mock implements CatalogRepository {}

void main() {
  late _MockCatalogRepository repository;

  setUpAll(() => registerFallbackValue(buildCategory()));

  setUp(() {
    repository = _MockCatalogRepository();
    when(() => repository.createCategory(any())).thenAnswer(
      (invocation) async =>
          Success(invocation.positionalArguments.single as Category),
    );
  });

  test('should add the category, trimmed, at the position given', () async {
    // Act
    final result = await CreateCategoryUseCase(repository, signedInAdmin())(
      const CreateCategoryParams(name: '  Vinos  ', sortOrder: 7),
    );

    // Assert
    final created =
        verify(() => repository.createCategory(captureAny())).captured.single
            as Category;
    expect(created.name, 'Vinos');
    expect(created.sortOrder, 7);
    expect(created.id, isNotEmpty);
    expect(created.createdAt, created.updatedAt);
    expect(result, isA<Success<Category, AppError>>());
  });

  test('should refuse a blank name — PR #1 review', () async {
    // Act
    final result = await CreateCategoryUseCase(repository, signedInAdmin())(
      const CreateCategoryParams(name: '   ', sortOrder: 0),
    );

    // Assert
    expect(
      result,
      isA<Error<Category, AppError>>().having(
        (e) => e.error.message,
        'message',
        CatalogStrings.categoryValidationNameRequired,
      ),
    );
    verifyNever(() => repository.createCategory(any()));
  });

  test('BR-113: should refuse the assistant', () async {
    // Act
    final result = await CreateCategoryUseCase(repository, signedInAssistant())(
      const CreateCategoryParams(name: 'Vinos', sortOrder: 0),
    );

    // Assert
    expect(
      result,
      isA<Error<Category, AppError>>().having(
        (e) => e.error.code,
        'code',
        'BR-113',
      ),
    );
    verifyNever(() => repository.createCategory(any()));
  });
}
