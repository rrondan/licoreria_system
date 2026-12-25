import 'dart:async';
import 'dart:ui' show AppExitResponse;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_theme.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/navigation/app_shell.dart';
import 'package:licoreria_system/core/navigation/leave_questions.dart';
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
      ..add(const QuickAddEvent.categorySelected('cat-1'))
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
        ..add(const QuickAddEvent.categorySelected('cat-1'))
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
    testWidgets('opened from the $origin, going back while it saves should '
        'wait for the answer and leave with the product', (tester) async {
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
        ..add(const QuickAddEvent.categorySelected('cat-1'))
        ..add(const QuickAddEvent.priceChanged('6.00'))
        ..add(const QuickAddEvent.submitted());
      await tester.pumpAndSettle();

      // Act: back while it saves.
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(QuickAddForm), findsOneWidget);
      expect(returned, isEmpty);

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
      expect(find.text(origin), findsOneWidget);
      expect(router.state.uri.path, '/');
      expect(returned, [if (returnsToSale) true else 'p-new']);
    });
  }

  testWidgets('a save that fails after she went back should keep the form, '
      'with what she wrote and the error', (tester) async {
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
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: BlocProvider.value(value: bloc, child: const QuickAddPageBody()),
      ),
    );
    await tester.pumpAndSettle();
    bloc
      ..add(const QuickAddEvent.nameChanged('Nuevo'))
      ..add(const QuickAddEvent.categorySelected('cat-1'))
      ..add(const QuickAddEvent.priceChanged('6.00'))
      ..add(const QuickAddEvent.submitted());
    await tester.pumpAndSettle();

    // Act
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    saving.complete(
      const Error(
        AppError.persistence(message: 'disk full', code: null, context: null),
      ),
    );
    await tester.pumpAndSettle();

    // Assert
    final state = bloc.state as QuickAddReady;
    expect(find.byType(QuickAddForm), findsOneWidget);
    expect(state.name, 'Nuevo');
    expect(state.errorMessage, 'disk full');
    expect(state.isSaving, isFalse);
  });

  for (final returnsToSale in [false, true]) {
    final origin = returnsToSale ? 'sale' : 'catalog';
    testWidgets('issue #72: opened from the $origin, no category is chosen, '
        'and saving asks for one before it goes on', (tester) async {
      // Arrange
      repository = _MockCatalogRepository();
      when(() => repository.watchCategories()).thenAnswer(
        (_) => Stream.value([
          buildCategory(id: 'cat-1', name: 'Cerveza'),
          buildCategory(id: 'cat-2', name: 'Ron', sortOrder: 1),
        ]),
      );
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
      // It fails, so that the page stays open: what matters is what was sent.
      when(() => quickAdd(any())).thenAnswer(
        (_) async => const Error(
          AppError.persistence(message: 'disk full', code: null, context: null),
        ),
      );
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
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: BlocProvider.value(
            value: bloc,
            child: QuickAddPageBody(returnsToSale: returnsToSale),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final save = find.byKey(const ValueKey('quick_add_submit'));
      final error = find.text(CatalogStrings.validationCategoryRequired);
      await tester.enterText(
        find.byKey(const ValueKey('quick_add_name')),
        'Ron Demo',
      );
      await tester.enterText(
        find.byKey(const ValueKey('quick_add_price')),
        '6.00',
      );

      // Act
      await tester.tap(save);
      await tester.pumpAndSettle();

      // Assert
      expect(error, findsOneWidget);
      verifyNever(() => quickAdd(any()));

      // Act
      await tester.tap(find.byKey(const ValueKey('quick_add_category_cat-2')));
      await tester.pumpAndSettle();

      // Assert
      expect(error, findsNothing);

      // Act
      await tester.tap(save);
      await tester.pumpAndSettle();

      // Assert
      final sent =
          verify(() => quickAdd(captureAny())).captured.single
              as QuickAddProductParams;
      expect(sent.categoryId, 'cat-2');
    });
  }

  group('D50.1: leaving with something written asks first', () {
    final question = find.text(CatalogStrings.leaveQuickAddQuestion);
    late LeaveQuestions questions;
    late QuickAddBloc bloc;
    late GoRouter router;
    late List<Object?> returned;

    Future<void> pumpPage(
      WidgetTester tester, {
      String? barcode,
      bool returnsToSale = false,
      QuickAddProductUseCase? quickAdd,
    }) async {
      repository = _MockCatalogRepository();
      when(() => repository.watchCategories())
          .thenAnswer((_) => Stream.value([buildCategory()]));
      questions = LeaveQuestions();
      returned = [];
      bloc = QuickAddBloc(
        repository,
        quickAdd ?? _MockQuickAddProductUseCase(),
        SetProductActiveUseCase(repository, signedInAdmin()),
      )..add(QuickAddEvent.opened(barcode: barcode, chained: false));
      addTearDown(bloc.close);
      tester.view
        ..physicalSize = storeScreen
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      router = GoRouter(
        routes: [
          StatefulShellRoute.indexedStack(
            builder: (context, state, navigationShell) => navigationShell,
            branches: [
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/',
                    builder: (context, state) => Scaffold(
                      body: TextButton(
                        onPressed: () async =>
                            returned.add(await context.push<Object>('/new')),
                        child: const Text('origin'),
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
                    path: '/other',
                    builder: (context, state) => const Text('other tab'),
                  ),
                ],
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(
          theme: AppTheme.lightTheme,
          routerConfig: router,
          builder: (context, child) =>
              LeaveQuestionsScope(questions: questions, child: child!),
        ),
      );
      await tester.tap(find.text('origin'));
      await tester.pumpAndSettle();
    }

    Future<void> write(WidgetTester tester, QuickAddEvent event) async {
      bloc.add(event);
      await tester.pumpAndSettle();
    }

    final ways = <String, Future<bool> Function(WidgetTester)>{
      'the back arrow': (tester) async {
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        return !tester.any(find.text(CatalogStrings.quickAddTitle));
      },
      '"Cancelar"': (tester) async {
        await tester.tap(find.text(AppStrings.cancel));
        await tester.pumpAndSettle();
        return !tester.any(find.text(CatalogStrings.quickAddTitle));
      },
    };

    for (final MapEntry(key: way, value: leave) in ways.entries) {
      testWidgets('$way asks once the name is typed, "Volver" keeps it, and '
          '"Salir sin guardar" leaves with none saved', (tester) async {
        // Arrange
        await pumpPage(tester);
        await write(tester, const QuickAddEvent.nameChanged('Ron'));

        // Act
        final left = await leave(tester);

        // Assert
        expect(question, findsOneWidget);
        expect(left, isFalse);

        // Act
        await tester.tap(find.text(CatalogStrings.leaveQuickAddBack));
        await tester.pumpAndSettle();

        // Assert
        expect(find.text(CatalogStrings.quickAddTitle), findsOneWidget);
        expect(bloc.state, isA<QuickAddReady>());
        expect((bloc.state as QuickAddReady).name, 'Ron');

        // Act
        await leave(tester);
        await tester.tap(find.text(CatalogStrings.leaveQuickAddConfirm));
        await tester.pumpAndSettle();

        // Assert
        expect(find.text('origin'), findsOneWidget);
        expect(returned, [null]);
      });

      testWidgets('$way leaves without asking when nothing is written', (
        tester,
      ) async {
        // Arrange
        await pumpPage(tester, barcode: '7750000000999');

        // Act
        final left = await leave(tester);

        // Assert — the code it came with is not something she wrote.
        expect(question, findsNothing);
        expect(left, isTrue);
      });
    }

    for (final (field, event) in [
      ('a price', const QuickAddEvent.priceChanged('4')),
      ('a surcharge', const QuickAddEvent.surchargeChanged('1')),
      ('a scanned code', const QuickAddEvent.barcodeChanged('7750000000111')),
    ]) {
      testWidgets('should ask with only $field written', (tester) async {
        // Arrange
        await pumpPage(tester);
        await write(tester, event);

        // Act
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();

        // Assert
        expect(question, findsOneWidget);
      });
    }

    testWidgets('a code that came with the page, changed by her, asks', (
      tester,
    ) async {
      // Arrange
      await pumpPage(tester, barcode: '7750000000999');
      await write(tester, const QuickAddEvent.barcodeChanged('7750000000111'));

      // Act
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Assert
      expect(question, findsOneWidget);
    });

    testWidgets('closing the program asks, and answers for it', (tester) async {
      // Arrange
      await pumpPage(tester);
      await write(tester, const QuickAddEvent.nameChanged('Ron'));

      // Act
      final kept = tester.binding.handleRequestAppExit();
      await tester.pumpAndSettle();
      await tester.tap(find.text(CatalogStrings.leaveQuickAddBack));
      await tester.pumpAndSettle();
      final closed = tester.binding.handleRequestAppExit();
      await tester.pumpAndSettle();
      await tester.tap(find.text(CatalogStrings.leaveQuickAddConfirm));
      await tester.pumpAndSettle();

      // Assert
      expect(await kept, AppExitResponse.cancel);
      expect(await closed, AppExitResponse.exit);
    });

    testWidgets('closing the program with nothing written does not ask', (
      tester,
    ) async {
      // Arrange
      await pumpPage(tester);

      // Act
      final answer = tester.binding.handleRequestAppExit();
      await tester.pumpAndSettle();

      // Assert
      expect(question, findsNothing);
      expect(await answer, AppExitResponse.exit);
    });

    testWidgets('the dark bar asks before "Cambiar usuario" and before the '
        'open Catálogo tab replaces it', (tester) async {
      // Arrange
      await pumpPage(tester);
      await write(tester, const QuickAddEvent.nameChanged('Ron'));

      // Act
      final signOut = questions.maySignOut();
      await tester.pumpAndSettle();

      // Assert
      expect(question, findsOneWidget);
      await tester.tap(find.text(CatalogStrings.leaveQuickAddBack));
      await tester.pumpAndSettle();
      expect(await signOut, isFalse);

      // Act
      final replace = questions.mayReplace(AppShell.catalogTab);
      await tester.pumpAndSettle();
      await tester.tap(find.text(CatalogStrings.leaveQuickAddConfirm));
      await tester.pumpAndSettle();

      // Assert
      expect(await replace, isTrue);
    });

    testWidgets('over a sale, the open Venta tab asks and the Catálogo one '
        'does not', (tester) async {
      // Arrange
      await pumpPage(tester, returnsToSale: true);
      await write(tester, const QuickAddEvent.nameChanged('Ron'));

      // Act
      final catalog = await questions.mayReplace(AppShell.catalogTab);
      final sale = questions.mayReplace(AppShell.saleTab);
      await tester.pumpAndSettle();

      // Assert
      expect(catalog, isTrue);
      expect(question, findsOneWidget);
      await tester.tap(find.text(CatalogStrings.leaveQuickAddBack));
      await tester.pumpAndSettle();
      expect(await sale, isFalse);
    });

    final saved = Success<ProductWithPackagings, AppError>(
      buildEntry(
        product: buildProduct(id: 'p-new', name: 'Nuevo'),
        packagings: [buildPackaging(productId: 'p-new', barcode: null)],
      ),
    );

    /// Fills the form and saves: the answer comes when the test completes it.
    Future<Completer<Result<ProductWithPackagings, AppError>>> pumpSaving(
      WidgetTester tester, {
      bool returnsToSale = false,
    }) async {
      final saving = Completer<Result<ProductWithPackagings, AppError>>();
      final quickAdd = _MockQuickAddProductUseCase();
      registerFallbackValue(
        const QuickAddProductParams(
          barcode: '',
          name: '',
          categoryId: '',
          price: 0,
          isChillable: false,
        ),
      );
      when(() => quickAdd(any())).thenAnswer((_) => saving.future);
      await pumpPage(tester, returnsToSale: returnsToSale, quickAdd: quickAdd);
      bloc
        ..add(const QuickAddEvent.nameChanged('Nuevo'))
        ..add(const QuickAddEvent.categorySelected('cat-1'))
        ..add(const QuickAddEvent.priceChanged('6.00'))
        ..add(const QuickAddEvent.submitted());
      await tester.pumpAndSettle();
      return saving;
    }

    testWidgets('while it saves, the way out asks nothing', (tester) async {
      // Arrange — a save that has not answered yet.
      final saving = await pumpSaving(tester);

      // Act
      final answer = tester.binding.handleRequestAppExit();
      final replaced = questions.mayReplace(AppShell.catalogTab);
      final signedOut = questions.maySignOut();
      await tester.pump();

      // Assert — closing the program goes ahead; the dark bar waits for the
      // product, which leaving would lose (issue #56).
      expect(question, findsNothing);
      expect(await answer, AppExitResponse.exit);
      expect(await replaced, isFalse);
      expect(await signedOut, isFalse);

      // Let the save answer: closing the BLoC waits for it.
      saving.complete(saved);
      await tester.pumpAndSettle();
    });

    testWidgets('issue #74: "Cancelar" is disabled while it saves, and enabled '
        'again when the save fails', (tester) async {
      // Arrange
      bool isEnabled() => tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, AppStrings.cancel),
          )
          .enabled;
      final saving = await pumpSaving(tester);

      // Act — the save answers before anything is asserted: closing the BLoC
      // waits for it, so a failure here would hang.
      final whileSaving = isEnabled();
      saving.complete(
        const Error(
          AppError.persistence(message: 'disk full', code: null, context: null),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(whileSaving, isFalse);
      expect(isEnabled(), isTrue);
    });

    for (final returnsToSale in [false, true]) {
      final origin = returnsToSale ? 'sale' : 'catalog';
      testWidgets('issue #74: opened from the $origin, a product saved while '
          'she is in another tab is not reported as about to be lost', (
        tester,
      ) async {
        // Arrange
        final saving = await pumpSaving(tester, returnsToSale: returnsToSale);
        router.go('/other');
        await tester.pumpAndSettle();
        saving.complete(saved);
        await tester.pumpAndSettle();
        expect(find.text('other tab'), findsOneWidget);

        // Act
        final signedOut = questions.maySignOut();
        await tester.pumpAndSettle();

        // Assert
        expect(question, findsNothing);
        expect(await signedOut, isTrue);

        // Act
        final closed = tester.binding.handleRequestAppExit();
        await tester.pumpAndSettle();

        // Assert
        expect(question, findsNothing);
        expect(await closed, AppExitResponse.exit);
      });
    }
  });
}
