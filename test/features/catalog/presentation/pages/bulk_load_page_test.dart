import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/design_system/theme/app_theme.dart';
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
}
