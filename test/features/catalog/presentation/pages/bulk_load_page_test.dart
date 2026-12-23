import 'dart:ui' show AppExitResponse;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_theme.dart';
import 'package:licoreria_system/core/navigation/app_shell.dart';
import 'package:licoreria_system/core/navigation/leave_questions.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/quick_add_product_usecase.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/set_product_active_usecase.dart';
import 'package:licoreria_system/features/catalog/presentation/bloc/quick_add_bloc.dart';
import 'package:licoreria_system/features/catalog/presentation/pages/bulk_load_page.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/catalog_fixtures.dart';
import '../../../../support/user_fixtures.dart';
import '../../../../support/widget_host.dart';

class _MockCatalogRepository extends Mock implements CatalogRepository {}

class _MockQuickAddProductUseCase extends Mock
    implements QuickAddProductUseCase {}

/// Bulk load at the store PC's size (ADR-0038), with a session longer than the
/// screen: the list scrolls rather than overflowing (PR #3 review S10).
void main() {
  late _MockCatalogRepository repository;

  setUpAll(() {
    registerFallbackValue(
      const QuickAddProductParams(
        barcode: '',
        name: '',
        categoryId: '',
        price: 0,
        isChillable: false,
      ),
    );
  });

  testWidgets('should list a long session at 1366×768', (tester) async {
    repository = _MockCatalogRepository();
    final quickAdd = _MockQuickAddProductUseCase();
    when(() => repository.watchCategories())
        .thenAnswer((_) => Stream.value([buildCategory()]));
    var created = 0;
    when(() => quickAdd(any())).thenAnswer((invocation) async {
      final params =
          invocation.positionalArguments.single as QuickAddProductParams;
      created++;
      return Success(
        buildEntry(
          product: buildProduct(id: 'new-$created', name: params.name),
        ),
      );
    });
    final bloc = QuickAddBloc(
      repository,
      quickAdd,
      SetProductActiveUseCase(repository, signedInAdmin()),
    )..add(const QuickAddEvent.opened(barcode: null, chained: true));
    addTearDown(bloc.close);
    tester.view
      ..physicalSize = storeScreen
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: BlocProvider.value(value: bloc, child: const BulkLoadPageBody()),
      ),
    );
    await tester.pumpAndSettle();

    for (var i = 0; i < 15; i++) {
      bloc
        ..add(QuickAddEvent.nameChanged('Producto $i'))
        ..add(const QuickAddEvent.categorySelected('cat-1'))
        ..add(const QuickAddEvent.priceChanged('2.50'))
        ..add(const QuickAddEvent.submitted());
      await tester.pumpAndSettle();
    }

    expect(find.text(CatalogStrings.bulkLoadSessionTitle), findsOneWidget);
    // Newest first, and the list scrolls: the latest is on screen.
    expect(find.text('Producto 14'), findsOneWidget);
    expect(bloc.state.sessionCount, 15);
  });

  testWidgets('should say the counter in the singular after one product', (
    tester,
  ) async {
    repository = _MockCatalogRepository();
    final quickAdd = _MockQuickAddProductUseCase();
    when(() => repository.watchCategories())
        .thenAnswer((_) => Stream.value([buildCategory()]));
    when(() => quickAdd(any())).thenAnswer((invocation) async {
      final params =
          invocation.positionalArguments.single as QuickAddProductParams;
      return Success(
        buildEntry(
          product: buildProduct(id: 'new-1', name: params.name),
        ),
      );
    });
    final bloc = QuickAddBloc(
      repository,
      quickAdd,
      SetProductActiveUseCase(repository, signedInAdmin()),
    )..add(const QuickAddEvent.opened(barcode: null, chained: true));
    addTearDown(bloc.close);
    tester.view
      ..physicalSize = storeScreen
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: BlocProvider.value(value: bloc, child: const BulkLoadPageBody()),
      ),
    );
    await tester.pumpAndSettle();

    bloc
      ..add(const QuickAddEvent.nameChanged('Producto 0'))
      ..add(const QuickAddEvent.categorySelected('cat-1'))
      ..add(const QuickAddEvent.priceChanged('2.50'))
      ..add(const QuickAddEvent.submitted());
    await tester.pumpAndSettle();

    expect(find.text('1 producto agregado en esta sesión'), findsOneWidget);
    expect(find.textContaining('1 productos'), findsNothing);
  });

  testWidgets('issue #72: only the first product asks for its category, and '
      'the next one keeps it', (tester) async {
    // Arrange
    repository = _MockCatalogRepository();
    final quickAdd = _MockQuickAddProductUseCase();
    when(() => repository.watchCategories()).thenAnswer(
      (_) => Stream.value([
        buildCategory(id: 'cat-1', name: 'Cerveza'),
        buildCategory(id: 'cat-2', name: 'Ron', sortOrder: 1),
      ]),
    );
    when(() => quickAdd(any())).thenAnswer((invocation) async {
      final params =
          invocation.positionalArguments.single as QuickAddProductParams;
      return Success(
        buildEntry(
          product: buildProduct(id: params.name, name: params.name),
        ),
      );
    });
    final bloc = QuickAddBloc(
      repository,
      quickAdd,
      SetProductActiveUseCase(repository, signedInAdmin()),
    )..add(const QuickAddEvent.opened(barcode: null, chained: true));
    addTearDown(bloc.close);
    tester.view
      ..physicalSize = storeScreen
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: BlocProvider.value(value: bloc, child: const BulkLoadPageBody()),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> save(String name) async {
      await tester.enterText(
        find.byKey(const ValueKey('quick_add_name')),
        name,
      );
      await tester.enterText(
        find.byKey(const ValueKey('quick_add_price')),
        '2.50',
      );
      await tester.tap(find.byKey(const ValueKey('quick_add_submit')));
      await tester.pumpAndSettle();
    }

    // Act
    await save('Ron Uno');

    // Assert
    expect(
      find.text(CatalogStrings.validationCategoryRequired),
      findsOneWidget,
    );
    verifyNever(() => quickAdd(any()));

    // Act
    await tester.tap(find.byKey(const ValueKey('quick_add_category_cat-2')));
    await tester.pumpAndSettle();
    await save('Ron Uno');
    await save('Ron Dos');

    // Assert
    final sent = verify(() => quickAdd(captureAny())).captured
        .cast<QuickAddProductParams>();
    expect(
      [for (final params in sent) (params.name, params.categoryId)],
      [('Ron Uno', 'cat-2'), ('Ron Dos', 'cat-2')],
    );
  });

  group('D50.2: leaving with something written asks first', () {
    final question = find.text(CatalogStrings.bulkLoadExitConfirmMessage);
    final stayButton = find.text(AppStrings.cancel);
    final leaveButton = find.widgetWithText(
      FilledButton,
      CatalogStrings.bulkLoadExit,
    );
    late LeaveQuestions questions;
    late QuickAddBloc bloc;

    Future<void> pumpPage(
      WidgetTester tester, {
      QuickAddProductUseCase? quickAdd,
    }) async {
      repository = _MockCatalogRepository();
      when(() => repository.watchCategories())
          .thenAnswer((_) => Stream.value([buildCategory()]));
      questions = LeaveQuestions();
      bloc = QuickAddBloc(
        repository,
        quickAdd ?? _MockQuickAddProductUseCase(),
        SetProductActiveUseCase(repository, signedInAdmin()),
      )..add(const QuickAddEvent.opened(barcode: null, chained: true));
      addTearDown(bloc.close);
      tester.view
        ..physicalSize = storeScreen
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final router = GoRouter(
        initialLocation: '/bulk-load',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const Text('catalog'),
            routes: [
              GoRoute(
                path: 'bulk-load',
                builder: (context, state) => BlocProvider.value(
                  value: bloc,
                  child: const BulkLoadPageBody(),
                ),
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
      await tester.pumpAndSettle();
    }

    Future<void> write(WidgetTester tester, QuickAddEvent event) async {
      bloc.add(event);
      await tester.pumpAndSettle();
    }

    final ways = <String, Finder>{
      'the back arrow': find.byType(BackButton),
      '"Salir"': find.widgetWithText(
        OutlinedButton,
        CatalogStrings.bulkLoadExit,
      ),
    };

    for (final MapEntry(key: way, value: button) in ways.entries) {
      testWidgets('$way asks once the name is typed, and "Cancelar" keeps '
          'it', (tester) async {
        // Arrange
        await pumpPage(tester);
        await write(tester, const QuickAddEvent.nameChanged('Ron'));

        // Act
        await tester.tap(button);
        await tester.pumpAndSettle();

        // Assert
        expect(question, findsOneWidget);

        // Act
        await tester.tap(stayButton);
        await tester.pumpAndSettle();

        // Assert
        expect(find.text(CatalogStrings.bulkLoadTitle), findsOneWidget);
        expect((bloc.state as QuickAddReady).name, 'Ron');

        // Act
        await tester.tap(button);
        await tester.pumpAndSettle();
        await tester.tap(leaveButton);
        await tester.pumpAndSettle();

        // Assert
        expect(find.text('catalog'), findsOneWidget);
      });

      testWidgets('$way leaves without asking when nothing is written', (
        tester,
      ) async {
        // Arrange
        await pumpPage(tester);

        // Act
        await tester.tap(button);
        await tester.pumpAndSettle();

        // Assert
        expect(question, findsNothing);
        expect(find.text('catalog'), findsOneWidget);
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

    testWidgets('closing the program asks, and answers for it', (tester) async {
      // Arrange
      await pumpPage(tester);
      await write(tester, const QuickAddEvent.nameChanged('Ron'));

      // Act
      final kept = tester.binding.handleRequestAppExit();
      await tester.pumpAndSettle();
      await tester.tap(stayButton);
      await tester.pumpAndSettle();
      final closed = tester.binding.handleRequestAppExit();
      await tester.pumpAndSettle();
      await tester.tap(leaveButton);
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
      await tester.tap(stayButton);
      await tester.pumpAndSettle();
      expect(await signOut, isFalse);

      // Act
      final replace = questions.mayReplace(AppShell.catalogTab);
      await tester.pumpAndSettle();
      await tester.tap(leaveButton);
      await tester.pumpAndSettle();

      // Assert
      expect(await replace, isTrue);
    });

    testWidgets('after a product is saved, nothing is left to ask about', (
      tester,
    ) async {
      // Arrange — the form is blank again, with its session list kept.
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
      when(() => quickAdd(any())).thenAnswer(
        (_) async => Success(
          buildEntry(
            product: buildProduct(id: 'new-1', name: 'Ron'),
          ),
        ),
      );
      await pumpPage(tester, quickAdd: quickAdd);
      bloc
        ..add(const QuickAddEvent.nameChanged('Ron'))
        ..add(const QuickAddEvent.categorySelected('cat-1'))
        ..add(const QuickAddEvent.priceChanged('2.50'))
        ..add(const QuickAddEvent.submitted());
      await tester.pumpAndSettle();

      // Act
      final may = await questions.maySignOut();

      // Assert
      expect(question, findsNothing);
      expect(may, isTrue);
    });
  });
}
