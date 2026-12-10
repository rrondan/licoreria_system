import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/rename_category_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/user_fixtures.dart';

class _MockCatalogRepository extends Mock implements CatalogRepository {}

void main() {
  late _MockCatalogRepository repository;

  setUp(() {
    repository = _MockCatalogRepository();
    when(() => repository.renameCategory(any(), any()))
        .thenAnswer((_) async => const Success(null));
  });

  test('should rename with the name trimmed', () async {
    // Act
    await RenameCategoryUseCase(repository, signedInAdmin())(
      const RenameCategoryParams(categoryId: 'c1', name: ' Piscos '),
    );

    // Assert
    verify(() => repository.renameCategory('c1', 'Piscos')).called(1);
  });

  test('should refuse a blank name', () async {
    // Act
    final result = await RenameCategoryUseCase(repository, signedInAdmin())(
      const RenameCategoryParams(categoryId: 'c1', name: ''),
    );

    // Assert
    expect(
      result,
      isA<Error<void, AppError>>().having(
        (e) => e.error.message,
        'message',
        CatalogStrings.categoryValidationNameRequired,
      ),
    );
    verifyNever(() => repository.renameCategory(any(), any()));
  });

  test('BR-113: should refuse the assistant', () async {
    // Act
    final result = await RenameCategoryUseCase(repository, signedInAssistant())(
      const RenameCategoryParams(categoryId: 'c1', name: 'Piscos'),
    );

    // Assert
    expect(
      result,
      isA<Error<void, AppError>>().having(
        (e) => e.error.code,
        'code',
        'BR-113',
      ),
    );
    verifyNever(() => repository.renameCategory(any(), any()));
  });
}
