import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/design_system/theme/app_theme.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/create_category_usecase.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/rename_category_usecase.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/reorder_categories_usecase.dart';
import 'package:licoreria_system/features/catalog/presentation/bloc/category_management_bloc.dart';
import 'package:licoreria_system/features/catalog/presentation/pages/category_management_page.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/catalog_fixtures.dart';
import '../../../../support/user_fixtures.dart';
import '../../../../support/widget_host.dart';

class _MockCatalogRepository extends Mock implements CatalogRepository {}

/// The categories at the store PC's size (ADR-0038), more of them than fit:
/// the list scrolls rather than overflowing (PR #3 review S10).
void main() {
  late _MockCatalogRepository repository;

  testWidgets('should lay out the categories and their counts at 1366×768', (
    tester,
  ) async {
    repository = _MockCatalogRepository();
    when(() => repository.watchCategories()).thenAnswer(
      (_) => Stream.value([
        for (var i = 0; i < 15; i++)
          buildCategory(id: 'cat-$i', name: 'Categoría $i', sortOrder: i),
      ]),
    );
    when(() => repository.watchCatalog()).thenAnswer(
      (_) => Stream.value([
        buildEntry(
          product: buildProduct(id: 'a', categoryId: 'cat-0'),
        ),
        buildEntry(
          product: buildProduct(id: 'b', categoryId: 'cat-0'),
        ),
      ]),
    );
    final bloc = CategoryManagementBloc(
      repository,
      CreateCategoryUseCase(repository, signedInAdmin()),
      RenameCategoryUseCase(repository, signedInAdmin()),
      ReorderCategoriesUseCase(repository, signedInAdmin()),
    )..add(const CategoryManagementEvent.opened());
    addTearDown(bloc.close);
    tester.view
      ..physicalSize = storeScreen
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: BlocProvider.value(
          value: bloc,
          child: const CategoryManagementPageBody(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(CatalogStrings.categoriesTitle), findsOneWidget);
    expect(find.text('Categoría 0'), findsOneWidget);
    expect(find.text('2 productos'), findsOneWidget);
  });
}
