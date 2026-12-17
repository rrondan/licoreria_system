import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:licoreria_system/core/design_system/theme/app_theme.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/quick_add_product_usecase.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/set_product_active_usecase.dart';
import 'package:licoreria_system/features/catalog/presentation/bloc/quick_add_bloc.dart';
import 'package:licoreria_system/features/catalog/presentation/pages/quick_add_page.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/widgets.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/catalog_fixtures.dart';
import '../../../../support/user_fixtures.dart';
import '../../../../support/widget_host.dart';

class _MockCatalogRepository extends Mock implements CatalogRepository {}

class _MockQuickAddProductUseCase extends Mock
    implements QuickAddProductUseCase {}

/// Quick add at the store PC's size (ADR-0038): an overflow at 1366×768 fails
/// the test (PR #3 review S10).
void main() {
  late _MockCatalogRepository repository;

  testWidgets('should lay out the panel and its aside at 1366×768', (
    tester,
  ) async {
    repository = _MockCatalogRepository();
    when(() => repository.watchCategories()).thenAnswer(
      (_) => Stream.value([
        for (var i = 0; i < 8; i++)
          buildCategory(id: 'cat-$i', name: 'Categoría $i', sortOrder: i),
      ]),
    );
    final bloc =
        QuickAddBloc(
          repository,
          _MockQuickAddProductUseCase(),
          SetProductActiveUseCase(repository, signedInAdmin()),
        )..add(
          const QuickAddEvent.opened(barcode: '7750000000999', chained: false),
        );
    addTearDown(bloc.close);
    tester.view
      ..physicalSize = storeScreen
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: BlocProvider.value(value: bloc, child: const QuickAddPageBody()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(CatalogStrings.quickAddTitle), findsOneWidget);
    expect(find.text('Categoría 7'), findsOneWidget);
  });

  testWidgets('opened from the catalog, it should go back saying which '
      'product was made, and none when she leaves without saving', (
    tester,
  ) async {
    // Arrange
    repository = _MockCatalogRepository();
    when(() => repository.watchCategories())
        .thenAnswer((_) => Stream.value([buildCategory()]));
    registerFallbackValue(
      const QuickAddProductParams(
        barcode: '',
        name: '',
        categoryId: '',
        price: 0,
        isChillable: false,
      ),
    );
    final quickAdd = _MockQuickAddProductUseCase();
    when(() => quickAdd(any())).thenAnswer(
      (_) async => Success(
        buildEntry(
          product: buildProduct(id: 'p-new', name: 'Nuevo'),
        ),
      ),
    );
    tester.view
      ..physicalSize = storeScreen
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final returned = <String?>[];
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Scaffold(
            body: TextButton(
              onPressed: () async =>
                  returned.add(await context.push<String>('/products/new')),
              child: const Text('catalog'),
            ),
          ),
          routes: [
            GoRoute(
              path: 'products/new',
              builder: (context, state) => BlocProvider(
                create: (_) =>
                    QuickAddBloc(
                      repository,
                      quickAdd,
                      SetProductActiveUseCase(repository, signedInAdmin()),
                    )..add(
                      const QuickAddEvent.opened(barcode: null, chained: false),
                    ),
                child: const QuickAddPageBody(),
              ),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
    );

    // Act
    await tester.tap(find.text('catalog'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tester.tap(find.text('catalog'));
    await tester.pumpAndSettle();
    BlocProvider.of<QuickAddBloc>(tester.element(find.byType(QuickAddForm)))
      ..add(const QuickAddEvent.nameChanged('Nuevo'))
      ..add(const QuickAddEvent.priceChanged('6.00'))
      ..add(const QuickAddEvent.submitted());
    await tester.pumpAndSettle();

    // Assert
    expect(returned, [null, 'p-new']);
    expect(find.text('catalog'), findsOneWidget);
  });

  testWidgets('BR-93: opened from a sale, leaving without saving pops back to '
      'it saying no product was made', (tester) async {
    // Arrange
    repository = _MockCatalogRepository();
    when(() => repository.watchCategories())
        .thenAnswer((_) => Stream.value([buildCategory()]));
    final bloc =
        QuickAddBloc(
          repository,
          _MockQuickAddProductUseCase(),
          SetProductActiveUseCase(repository, signedInAssistant()),
        )..add(
          const QuickAddEvent.opened(barcode: '7750000000999', chained: false),
        );
    addTearDown(bloc.close);
    tester.view
      ..physicalSize = storeScreen
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    bool? returned;
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Scaffold(
            body: TextButton(
              onPressed: () async =>
                  returned = await context.push<bool>('/sale/new-product'),
              child: const Text('sale'),
            ),
          ),
          routes: [
            GoRoute(
              path: 'sale/new-product',
              builder: (context, state) => BlocProvider.value(
                value: bloc,
                child: const QuickAddPageBody(returnsToSale: true),
              ),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
    );
    await tester.tap(find.text('sale'));
    await tester.pumpAndSettle();

    // Act
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // Assert
    expect(returned, isFalse);
    expect(find.text('sale'), findsOneWidget);
  });
}
