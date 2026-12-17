import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:licoreria_system/core/design_system/theme/app_theme.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product_with_packagings.dart';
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
          packagings: [buildPackaging(productId: 'p-new', barcode: null)],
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

  for (final returnsToSale in [false, true]) {
    final origin = returnsToSale ? 'sale' : 'catalog';
    testWidgets('opened from the $origin, a save that answers while she is in '
        'another tab should leave that tab alone, and the screen should close '
        'once she is back, as if she had waited', (tester) async {
      // Arrange: she saves, and opens a screen of another tab.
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
      final saving = Completer<Result<ProductWithPackagings, AppError>>();
      final quickAdd = _MockQuickAddProductUseCase();
      when(() => quickAdd(any())).thenAnswer((_) => saving.future);
      final bloc = QuickAddBloc(
        repository,
        quickAdd,
        SetProductActiveUseCase(repository, signedInAdmin()),
      )..add(const QuickAddEvent.opened(barcode: null, chained: false));
      addTearDown(bloc.close);
      tester.view
        ..physicalSize = storeScreen
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final returned = <Object?>[];
      late StatefulNavigationShell tabs;
      final router = GoRouter(
        routes: [
          StatefulShellRoute.indexedStack(
            builder: (context, state, navigationShell) =>
                tabs = navigationShell,
            branches: [
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/',
                    builder: (context, state) => Scaffold(
                      body: TextButton(
                        onPressed: () async =>
                            returned.add(await context.push<Object>('/new')),
                        child: Text(origin),
                      ),
                    ),
                    routes: [
                      GoRoute(
                        path: 'new',
                        builder: (context, state) => BlocProvider.value(
                          value: bloc,
                          child: QuickAddPageBody(returnsToSale: returnsToSale),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/purchases',
                    builder: (context, state) => const Text('purchases'),
                    routes: [
                      GoRoute(
                        path: 'suppliers',
                        builder: (context, state) => const Text('suppliers'),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
      );
      await tester.tap(find.text(origin));
      await tester.pumpAndSettle();
      bloc
        ..add(const QuickAddEvent.nameChanged('Nuevo'))
        ..add(const QuickAddEvent.priceChanged('6.00'))
        ..add(const QuickAddEvent.submitted());
      await tester.pumpAndSettle();
      router.go('/purchases/suppliers');
      await tester.pumpAndSettle();

      // Act
      saving.complete(
        Success(
          buildEntry(
            product: buildProduct(id: 'p-new', name: 'Nuevo'),
            packagings: [buildPackaging(productId: 'p-new', barcode: null)],
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('suppliers'), findsOneWidget);
      expect(router.state.uri.path, '/purchases/suppliers');

      // Act: back in her tab.
      tabs.goBranch(0);
      await tester.pumpAndSettle();

      // Assert: the form is gone, for the router too.
      final saved = returnsToSale ? true : 'p-new';
      expect(find.byType(QuickAddForm), findsNothing);
      expect(find.text(origin), findsOneWidget);
      expect(router.state.uri.path, '/');
      expect(returned, [saved]);

      // Act: the next product opens one screen, and saving it closes it.
      await tester.tap(find.text(origin));
      await tester.pumpAndSettle();
      bloc.add(const QuickAddEvent.submitted());
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(QuickAddForm), findsNothing);
      expect(find.text(origin), findsOneWidget);
      expect(router.state.uri.path, '/');
      expect(returned, [saved, saved]);
    });
  }

  for (final returnsToSale in [false, true]) {
    final origin = returnsToSale ? 'sale' : 'catalog';
    testWidgets('opened from the $origin, a save that answers while she is '
        'already going back should leave the $origin where it is', (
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
      final saving = Completer<Result<ProductWithPackagings, AppError>>();
      final quickAdd = _MockQuickAddProductUseCase();
      when(() => quickAdd(any())).thenAnswer((_) => saving.future);
      final bloc = QuickAddBloc(
        repository,
        quickAdd,
        SetProductActiveUseCase(repository, signedInAdmin()),
      )..add(const QuickAddEvent.opened(barcode: null, chained: false));
      addTearDown(bloc.close);
      tester.view
        ..physicalSize = storeScreen
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final returned = <Object?>[];
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: TextButton(
                onPressed: () async =>
                    returned.add(await context.push<Object>('/new')),
                child: Text(origin),
              ),
            ),
            routes: [
              GoRoute(
                path: 'new',
                builder: (context, state) => BlocProvider.value(
                  value: bloc,
                  child: QuickAddPageBody(returnsToSale: returnsToSale),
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
      await tester.tap(find.text(origin));
      await tester.pumpAndSettle();
      bloc
        ..add(const QuickAddEvent.nameChanged('Nuevo'))
        ..add(const QuickAddEvent.priceChanged('6.00'))
        ..add(const QuickAddEvent.submitted());
      await tester.pumpAndSettle();

      // Act: back while it saves, and the save answers as the screen goes.
      await tester.tap(find.byType(BackButton));
      await tester.pump(const Duration(milliseconds: 50));
      saving.complete(
        Success(
          buildEntry(
            product: buildProduct(id: 'p-new', name: 'Nuevo'),
            packagings: [buildPackaging(productId: 'p-new', barcode: null)],
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(origin), findsOneWidget);
      expect(router.state.uri.path, '/');
      expect(returned, [if (returnsToSale) false else null]);
    });
  }
}
