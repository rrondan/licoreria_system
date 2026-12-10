import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/category.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product_with_packagings.dart';
import 'package:licoreria_system/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/create_category_usecase.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/rename_category_usecase.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/reorder_categories_usecase.dart';
import 'package:licoreria_system/features/catalog/presentation/bloc/category_management_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/catalog_fixtures.dart';
import '../../../../support/user_fixtures.dart';

class _MockCatalogRepository extends Mock implements CatalogRepository {}

void main() {
  late _MockCatalogRepository repository;

  setUpAll(() {
    registerFallbackValue(buildCategory());
  });

  setUp(() {
    repository = _MockCatalogRepository();
    when(() => repository.watchCatalog())
        .thenAnswer((_) => const Stream<List<ProductWithPackagings>>.empty());
  });

  CategoryManagementBloc build() => CategoryManagementBloc(
    repository,
    CreateCategoryUseCase(repository, signedInAdmin()),
    RenameCategoryUseCase(repository, signedInAdmin()),
    ReorderCategoriesUseCase(repository, signedInAdmin()),
  );

  group('opened', () {
    blocTest<CategoryManagementBloc, CategoryManagementState>(
      'should move from loading to ready with the streamed categories',
      build: build,
      setUp: () {
        when(() => repository.watchCategories())
            .thenAnswer((_) => Stream.value([buildCategory()]));
      },
      act: (bloc) => bloc.add(const CategoryManagementEvent.opened()),
      expect: () => [
        isA<CategoryManagementReady>().having(
          (s) => s.categories,
          'categories',
          [buildCategory()],
        ),
      ],
    );

    blocTest<CategoryManagementBloc, CategoryManagementState>(
      'should count the products in each category, inactive ones included',
      build: build,
      setUp: () {
        when(() => repository.watchCategories())
            .thenAnswer((_) => Stream.value([buildCategory()]));
        when(() => repository.watchCatalog()).thenAnswer(
          (_) => Stream.value([
            buildEntry(product: buildProduct(id: 'a')),
            buildEntry(product: buildProduct(id: 'b', isActive: false)),
            buildEntry(
              product: buildProduct(id: 'c', categoryId: 'cat-2'),
            ),
          ]),
        );
      },
      act: (bloc) => bloc.add(const CategoryManagementEvent.opened()),
      // An inactive product is still filed under its category, so a rename
      // touches it too.
      verify: (bloc) {
        final state = bloc.state as CategoryManagementReady;
        expect(state.productCounts, {'cat-1': 2, 'cat-2': 1});
      },
    );
  });

  blocTest<CategoryManagementBloc, CategoryManagementState>(
    'should count the products when the catalog arrives before the '
    'categories — PR #3 review S10',
    build: build,
    setUp: () {
      final categories = StreamController<List<Category>>();
      final catalog = StreamController<List<ProductWithPackagings>>();
      addTearDown(categories.close);
      addTearDown(catalog.close);
      when(() => repository.watchCategories())
          .thenAnswer((_) => categories.stream);
      when(() => repository.watchCatalog()).thenAnswer((_) => catalog.stream);
      // The catalog lands first, while the screen is still loading.
      Future<void>.delayed(Duration.zero, () {
        catalog.add([
          buildEntry(product: buildProduct(id: 'a')),
          buildEntry(
            product: buildProduct(id: 'c', categoryId: 'cat-2'),
          ),
        ]);
        Future<void>.delayed(
          Duration.zero,
          () => categories.add([buildCategory()]),
        );
      });
    },
    act: (bloc) => bloc.add(const CategoryManagementEvent.opened()),
    wait: const Duration(milliseconds: 10),
    verify: (bloc) {
      final state = bloc.state as CategoryManagementReady;
      expect(state.productCounts, {'cat-1': 1, 'cat-2': 1});
    },
  );

  group('createRequested', () {
    blocTest<CategoryManagementBloc, CategoryManagementState>(
      'should assign the next sortOrder and call the repository',
      build: build,
      seed: () => CategoryManagementState.ready(
        categories: [
          buildCategory(),
          buildCategory(id: 'cat-2', name: 'Ron'),
        ],
      ),
      setUp: () {
        when(() => repository.createCategory(any()))
            .thenAnswer((_) async => Success(buildCategory(id: 'cat-3')));
      },
      act: (bloc) =>
          bloc.add(const CategoryManagementEvent.createRequested('Whisky')),
      verify: (_) {
        final captured =
            verify(() => repository.createCategory(captureAny()))
                    .captured
                    .single
                as Category;
        expect(captured.name, 'Whisky');
        expect(captured.sortOrder, 2);
      },
    );

    blocTest<CategoryManagementBloc, CategoryManagementState>(
      'should surface the error without losing the current list',
      build: build,
      seed: () => CategoryManagementState.ready(categories: [buildCategory()]),
      setUp: () {
        when(() => repository.createCategory(any())).thenAnswer(
          (_) async => const Error(
            AppError.persistence(
              message: 'ya existe',
              code: '2067',
              context: 'createCategory',
            ),
          ),
        );
      },
      act: (bloc) =>
          bloc.add(const CategoryManagementEvent.createRequested('Cerveza')),
      expect: () => [
        isA<CategoryManagementReady>()
            .having((s) => s.errorMessage, 'errorMessage', 'ya existe')
            .having((s) => s.categories, 'categories', [buildCategory()]),
      ],
    );
  });

  group('blank names — PR #1 review', () {
    for (final blank in ['', '   ']) {
      blocTest<CategoryManagementBloc, CategoryManagementState>(
        'should refuse to create a category named "$blank"',
        build: build,
        seed: () =>
            CategoryManagementState.ready(categories: [buildCategory()]),
        act: (bloc) => bloc.add(CategoryManagementEvent.createRequested(blank)),
        expect: () => [
          isA<CategoryManagementReady>().having(
            (s) => s.errorMessage,
            'errorMessage',
            CatalogStrings.categoryValidationNameRequired,
          ),
        ],
        verify: (_) => verifyNever(() => repository.createCategory(any())),
      );

      blocTest<CategoryManagementBloc, CategoryManagementState>(
        'should refuse to rename a category to "$blank"',
        build: build,
        seed: () =>
            CategoryManagementState.ready(categories: [buildCategory()]),
        act: (bloc) =>
            bloc.add(CategoryManagementEvent.renameRequested('cat-1', blank)),
        expect: () => [
          isA<CategoryManagementReady>().having(
            (s) => s.errorMessage,
            'errorMessage',
            CatalogStrings.categoryValidationNameRequired,
          ),
        ],
        verify: (_) =>
            verifyNever(() => repository.renameCategory(any(), any())),
      );
    }

    blocTest<CategoryManagementBloc, CategoryManagementState>(
      'should store the name without the spaces around it',
      build: build,
      seed: () => CategoryManagementState.ready(categories: [buildCategory()]),
      setUp: () {
        when(() => repository.createCategory(any()))
            .thenAnswer((_) async => Success(buildCategory(id: 'cat-2')));
      },
      act: (bloc) =>
          bloc.add(const CategoryManagementEvent.createRequested('  Pisco  ')),
      verify: (_) {
        final captured =
            verify(() => repository.createCategory(captureAny()))
                    .captured
                    .single
                as Category;
        expect(captured.name, 'Pisco');
      },
    );
  });

  group('renameRequested', () {
    blocTest<CategoryManagementBloc, CategoryManagementState>(
      'should forward the id and the new name to the repository',
      build: build,
      seed: () => CategoryManagementState.ready(categories: [buildCategory()]),
      setUp: () {
        when(() => repository.renameCategory('cat-1', 'Cervezas artesanales'))
            .thenAnswer((_) async => const Success(null));
      },
      act: (bloc) => bloc.add(
        const CategoryManagementEvent.renameRequested(
          'cat-1',
          'Cervezas artesanales',
        ),
      ),
      verify: (_) {
        verify(() => repository.renameCategory('cat-1', 'Cervezas artesanales'))
            .called(1);
      },
    );
  });

  group('reordered', () {
    blocTest<CategoryManagementBloc, CategoryManagementState>(
      'should forward the complete ordered id list to the repository',
      build: build,
      seed: () => CategoryManagementState.ready(
        categories: [
          buildCategory(),
          buildCategory(id: 'cat-2', name: 'Ron'),
        ],
      ),
      setUp: () {
        when(() => repository.reorderCategories(['cat-2', 'cat-1']))
            .thenAnswer((_) async => const Success(null));
      },
      act: (bloc) =>
          bloc.add(const CategoryManagementEvent.reordered(['cat-2', 'cat-1'])),
      verify: (_) {
        verify(() => repository.reorderCategories(['cat-2', 'cat-1']))
            .called(1);
      },
    );
  });
}
