import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_theme.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/inventory/stock_exit_type.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/category.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_type.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product_with_packagings.dart';
import 'package:licoreria_system/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/record_stock_exit_usecase.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/record_stocktake_usecase.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/set_product_active_usecase.dart';
import 'package:licoreria_system/features/catalog/presentation/bloc/catalog_bloc.dart';
import 'package:licoreria_system/features/catalog/presentation/pages/catalog_page.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/widgets.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/catalog_fixtures.dart';
import '../../../../support/license_mocks.dart';
import '../../../../support/user_fixtures.dart';
import '../../../../support/widget_host.dart';

class _MockCatalogRepository extends Mock implements CatalogRepository {}

/// The catalog screen.
///
/// ADR-0017 does not pursue widget coverage systematically, but it does require
/// tests where a mistake costs money or misleads. Here that is the stock figure and
/// the price: a screen that renders a negative stock as zero, or a crate's chilled
/// surcharge multiplied by its factor, would be believed.
///
/// Rendered at **1366×768**, the store PC's screen (ADR-0038). An overflow at
/// that size fails the test, which is the cheapest guard the layout has.
///
/// Built without `getIt` — the page provides the BLoC through the container, so the
/// tests mount the view with a `BlocProvider` of their own rather than resetting a
/// global.
void main() {
  late _MockCatalogRepository repository;

  setUp(() {
    repository = _MockCatalogRepository();
    when(() => repository.watchCategories())
        .thenAnswer((_) => Stream.value(const <Category>[]));
  });

  Widget wrap(CatalogBloc bloc, {required bool canEdit}) => MaterialApp(
    theme: AppTheme.lightTheme,
    home: BlocProvider.value(
      value: bloc,
      child: CatalogPageBody(canEdit: canEdit),
    ),
  );

  /// With [quickAdd] in the place of the quick add screen, when given.
  Future<CatalogBloc> pumpCatalog(
    WidgetTester tester, {
    bool canEdit = true,
    GoRouterWidgetBuilder? quickAdd,
  }) async {
    tester.view
      ..physicalSize = const Size(1366, 768)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final bloc = CatalogBloc(
      repository,
      SetProductActiveUseCase(repository, signedInAdmin()),
      RecordStocktakeUseCase(repository, signedInAdmin()),
      RecordStockExitUseCase(repository, signedInAdmin(), FakeLicensing()),
    )..add(const CatalogEvent.opened());
    addTearDown(bloc.close);
    if (quickAdd == null) {
      await tester.pumpWidget(wrap(bloc, canEdit: canEdit));
    } else {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => BlocProvider.value(
              value: bloc,
              child: CatalogPageBody(canEdit: canEdit),
            ),
            routes: [GoRoute(path: 'products/new', builder: quickAdd)],
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
      );
    }
    await tester.pumpAndSettle();
    return bloc;
  }

  Finder inTable(Finder finder) =>
      find.descendant(of: find.byType(CatalogTable), matching: finder);

  Finder inPane(Finder finder) =>
      find.descendant(of: find.byType(CatalogDetailPane), matching: finder);

  testWidgets('should show the product with its packagings and prices', (
    tester,
  ) async {
    // Arrange
    when(() => repository.watchCatalog()).thenAnswer(
      (_) => Stream.value([
        buildEntry(
          product: buildProduct(name: 'Cerveza Pilsen 650ml retornable'),
          packagings: [
            buildPackaging(id: 'p1', factor: 1, price: 400),
            buildPackaging(
              id: 'p2',
              name: 'Jaba x12',
              factor: 12,
              price: 4500,
              barcode: null,
              chilledSurcharge: 500,
              isDefault: false,
            ),
          ],
        ),
      ]),
    );

    // Act
    await pumpCatalog(tester);

    // Assert — one row in the table, its detail in the pane.
    expect(
      inTable(find.text('Cerveza Pilsen 650ml retornable')),
      findsOneWidget,
    );
    expect(
      inPane(find.text('Cerveza Pilsen 650ml retornable')),
      findsOneWidget,
    );
    // The table's price column is the unit price, whatever the default is.
    expect(inTable(find.text('S/ 4.00')), findsOneWidget);
    // The factor beside the name: price does not derive from it (BR-02).
    expect(
      inPane(find.textContaining('Unidad', findRichText: true)),
      findsOneWidget,
    );
    expect(
      inPane(find.textContaining('× 12', findRichText: true)),
      findsOneWidget,
    );
    // Céntimos rendered as soles, with the symbol leading as the receipt writes it.
    expect(inPane(find.text('S/ 4.00')), findsOneWidget);
    expect(inPane(find.text('S/ 45.00')), findsOneWidget);
    // BR-16: the crate's surcharge is its own S/5.00, not twelve bottle
    // surcharges. A screen that multiplied it would be believed.
    expect(inPane(find.textContaining('S/ 5.00')), findsOneWidget);
    // BR-03: a pack with no barcode says so, rather than showing a blank.
    expect(inPane(find.text(CatalogStrings.noBarcode)), findsOneWidget);
  });

  testWidgets('BR-23: should show negative stock rather than clamp it', (
    tester,
  ) async {
    // Arrange
    when(() => repository.watchCatalog()).thenAnswer(
      (_) => Stream.value([
        buildEntry(product: buildProduct(currentStock: -3, reorderLevel: 12)),
      ]),
    );

    // Act
    await pumpCatalog(tester);

    // Assert
    // Negative stock means goods left the shelf without being recorded. Showing
    // zero would erase the only signal there is — in the table and in the pane.
    expect(inTable(find.text('-3')), findsOneWidget);
    expect(inTable(find.text(CatalogStrings.negativeStock)), findsOneWidget);
    expect(
      inPane(find.text('-3 unidades', findRichText: true)),
      findsOneWidget,
    );
  });

  testWidgets('BR-64: should mark a product at or below its reorder level', (
    tester,
  ) async {
    // Arrange
    when(() => repository.watchCatalog()).thenAnswer(
      (_) => Stream.value([
        buildEntry(product: buildProduct(currentStock: 8, reorderLevel: 24)),
      ]),
    );

    // Act
    await pumpCatalog(tester);

    // Assert
    expect(
      inTable(find.text(CatalogStrings.belowReorderLevel)),
      findsOneWidget,
    );
  });

  testWidgets('BR-08: should filter as she types', (tester) async {
    // Arrange
    when(() => repository.watchCatalog()).thenAnswer(
      (_) => Stream.value([
        buildEntry(
          product: buildProduct(id: 'a', name: 'Cerveza Pilsen 650ml'),
        ),
        buildEntry(
          product: buildProduct(id: 'b', name: 'Ron Cartavio 750ml'),
          packagings: [buildPackaging(id: 'k2', barcode: '7751271007011')],
        ),
      ]),
    );
    await pumpCatalog(tester);

    // Act
    await tester.enterText(find.byType(TextField), 'ron');
    await tester.pumpAndSettle();

    // Assert
    expect(inTable(find.text('Ron Cartavio 750ml')), findsOneWidget);
    expect(find.text('Cerveza Pilsen 650ml'), findsNothing);
  });

  testWidgets('should filter by the chip she picks, with its count', (
    tester,
  ) async {
    // Arrange
    when(() => repository.watchCategories()).thenAnswer(
      (_) => Stream.value([
        buildCategory(id: 'cat-1', name: 'Cerveza'),
        buildCategory(id: 'cat-2', name: 'Pisco', sortOrder: 1),
      ]),
    );
    when(() => repository.watchCatalog()).thenAnswer(
      (_) => Stream.value([
        buildEntry(
          product: buildProduct(id: 'a', name: 'Cerveza Pilsen 650ml'),
        ),
        buildEntry(
          product: buildProduct(
            id: 'b',
            name: 'Pisco Quebranta 700ml',
            categoryId: 'cat-2',
          ),
        ),
      ]),
    );
    await pumpCatalog(tester);

    // Act
    await tester.tap(find.text('Pisco · 1'));
    await tester.pumpAndSettle();

    // Assert
    expect(inTable(find.text('Pisco Quebranta 700ml')), findsOneWidget);
    expect(find.text('Cerveza Pilsen 650ml'), findsNothing);
    // The category column names the category, not its id.
    expect(inTable(find.text('Pisco')), findsOneWidget);
  });

  testWidgets('should move the selection with ↓ without leaving the search', (
    tester,
  ) async {
    // Arrange
    when(() => repository.watchCatalog()).thenAnswer(
      (_) => Stream.value([
        buildEntry(
          product: buildProduct(id: 'a', name: 'Cerveza Pilsen 650ml'),
        ),
        buildEntry(
          product: buildProduct(id: 'b', name: 'Ron Cartavio 750ml'),
        ),
      ]),
    );
    await pumpCatalog(tester);
    expect(inPane(find.text('Cerveza Pilsen 650ml')), findsOneWidget);

    // Act — focus is in the search field, where the scanner types.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();

    // Assert
    expect(inPane(find.text('Ron Cartavio 750ml')), findsOneWidget);
    expect(inPane(find.text('Cerveza Pilsen 650ml')), findsNothing);
  });

  testWidgets('should show the clicked row in the pane', (tester) async {
    // Arrange
    when(() => repository.watchCatalog()).thenAnswer(
      (_) => Stream.value([
        buildEntry(
          product: buildProduct(id: 'a', name: 'Cerveza Pilsen 650ml'),
        ),
        buildEntry(
          product: buildProduct(id: 'b', name: 'Ron Cartavio 750ml'),
        ),
      ]),
    );
    await pumpCatalog(tester);

    // Act
    await tester.tap(inTable(find.text('Ron Cartavio 750ml')));
    await tester.pumpAndSettle();

    // Assert
    expect(inPane(find.text('Ron Cartavio 750ml')), findsOneWidget);
  });

  testWidgets('should deactivate the product the pane shows', (tester) async {
    // Arrange
    when(() => repository.watchCatalog()).thenAnswer(
      (_) => Stream.value([buildEntry(product: buildProduct(id: 'a'))]),
    );
    when(() => repository.setProductActive('a', isActive: false))
        .thenAnswer((_) async => const Success(null));
    await pumpCatalog(tester);

    // Act
    await tester.tap(inPane(find.text(CatalogStrings.deactivateProduct)));
    await tester.pumpAndSettle();

    // Assert
    verify(() => repository.setProductActive('a', isActive: false)).called(1);
  });

  testWidgets('should tell her nothing matched, quoting what she typed', (
    tester,
  ) async {
    // Arrange
    when(() => repository.watchCatalog())
        .thenAnswer((_) => Stream.value([buildEntry()]));
    await pumpCatalog(tester);

    // Act
    await tester.enterText(find.byType(TextField), 'zzzz');
    await tester.pumpAndSettle();

    // Assert
    // Distinct from an empty catalog, which is a different situation and gets a
    // different sentence.
    expect(find.textContaining('zzzz'), findsWidgets);
    expect(find.text(CatalogStrings.emptyCatalog), findsNothing);
    expect(find.text(CatalogStrings.noProductSelected), findsOneWidget);
  });

  testWidgets('should say the catalog is empty when there are no products', (
    tester,
  ) async {
    // Arrange
    when(() => repository.watchCatalog()).thenAnswer((_) => Stream.value([]));

    // Act
    await pumpCatalog(tester);

    // Assert
    expect(find.text(CatalogStrings.emptyCatalog), findsOneWidget);
  });

  testWidgets('BR-92: should look up an exact barcode when Enter is pressed', (
    tester,
  ) async {
    // Arrange
    final match = buildEntry(
      product: buildProduct(id: 'b', name: 'Ron Cartavio 750ml'),
    );
    when(() => repository.watchCatalog())
        .thenAnswer((_) => Stream.value([buildEntry(), match]));
    when(() => repository.findByBarcode('7751271007011'))
        .thenAnswer((_) async => Success(match));
    await pumpCatalog(tester);

    // Act
    // Which is also what the scanner does: it types the code and presses Enter.
    await tester.enterText(find.byType(TextField), '7751271007011');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    // Assert — found, and selected, so the pane shows it.
    verify(() => repository.findByBarcode('7751271007011')).called(1);
    expect(find.text(CatalogStrings.barcodeFound), findsOneWidget);
    expect(inPane(find.text('Ron Cartavio 750ml')), findsOneWidget);
  });

  testWidgets(
    'BR-93: should offer to create a typed unknown barcode without Enter',
    (tester) async {
      // Arrange
      when(() => repository.watchCatalog())
          .thenAnswer((_) => Stream.value([buildEntry()]));
      await pumpCatalog(tester);

      // Act — typed by hand, no Enter: the scanner would have sent one.
      await tester.enterText(find.byType(TextField), '7750000000001');
      await tester.pumpAndSettle();

      // Assert
      expect(
        find.text(
          'Si 7750000000001 es un código de barras, puedes crear el '
          'producto con él.',
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(CatalogNotice),
          matching: find.text(CatalogStrings.newProduct),
        ),
        findsOneWidget,
      );
      // An offer, not a lookup: nothing was asked of the database.
      verifyNever(() => repository.findByBarcode(any()));
    },
  );

  testWidgets('BR-93: both notices about an unknown barcode should open quick '
      'add with that barcode, and "Nuevo producto" with none', (tester) async {
    // Arrange
    const unknown = '7750000000001';
    when(() => repository.watchCatalog())
        .thenAnswer((_) => Stream.value([buildEntry()]));
    when(() => repository.findByBarcode(unknown))
        .thenAnswer((_) async => const Success(null));
    final opened = <String?>[];
    await pumpCatalog(
      tester,
      quickAdd: (context, state) => Scaffold(
        body: TextButton(
          onPressed: () {
            opened.add(state.uri.queryParameters['barcode']);
            context.pop();
          },
          child: const Text('back'),
        ),
      ),
    );
    Future<void> press(Finder button) async {
      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.tap(find.text('back'));
      await tester.pumpAndSettle();
    }

    final inNotice = find.descendant(
      of: find.byType(CatalogNotice),
      matching: find.text(CatalogStrings.newProduct),
    );

    // Act: nothing typed, then typed by hand, then scanned.
    await press(find.text(CatalogStrings.newProduct));
    await tester.enterText(find.byType(TextField), unknown);
    await tester.pumpAndSettle();
    expect(find.textContaining('Si $unknown es un código'), findsOneWidget);
    await press(inNotice);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.textContaining('Si $unknown es un código'), findsNothing);
    await press(inNotice);

    // Assert
    expect(opened, [null, unknown, unknown]);
  });

  testWidgets('a product just created should be the one selected, with the '
      'search and the chip that would hide it cleared', (tester) async {
    // Arrange: "Nuevo" comes after the first row, in another category.
    final beer = buildEntry(
      product: buildProduct(id: 'p-beer', name: 'Cerveza', categoryId: 'c-1'),
      packagings: [buildPackaging(id: 'k-beer', productId: 'p-beer')],
    );
    final created = buildEntry(
      product: buildProduct(id: 'p-new', name: 'Nuevo', categoryId: 'c-2'),
      packagings: [
        buildPackaging(id: 'k-new', productId: 'p-new', barcode: null),
      ],
    );
    final catalog = StreamController<List<ProductWithPackagings>>();
    addTearDown(catalog.close);
    when(() => repository.watchCatalog()).thenAnswer((_) => catalog.stream);
    when(() => repository.watchCategories()).thenAnswer(
      (_) => Stream.value([
        buildCategory(id: 'c-1', name: 'Cervezas'),
        buildCategory(id: 'c-2', name: 'Gaseosas'),
      ]),
    );
    final bloc = await pumpCatalog(
      tester,
      quickAdd: (context, state) => Scaffold(
        body: TextButton(
          onPressed: () => context.pop('p-new'),
          child: const Text('save'),
        ),
      ),
    );
    catalog.add([beer]);
    await tester.pumpAndSettle();
    bloc.add(const CatalogEvent.filterSelected(CatalogFilter.category('c-1')));
    await tester.enterText(find.byType(TextField), 'cerv');
    await tester.pumpAndSettle();

    // Act: back on the page, a list read before the save arrives first.
    await tester.tap(find.text(CatalogStrings.newProduct));
    await tester.pumpAndSettle();
    await tester.tap(find.text('save'));
    await tester.pumpAndSettle();
    catalog.add([beer]);
    await tester.pumpAndSettle();
    catalog.add([beer, created]);
    await tester.pumpAndSettle();

    // Assert
    expect(inPane(find.text('Nuevo')), findsOneWidget);
    expect(inTable(find.text('Nuevo')), findsOneWidget);
    expect(inTable(find.text('Cerveza')), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
  });

  testWidgets('should not offer to create a product from a name', (
    tester,
  ) async {
    // Arrange
    when(() => repository.watchCatalog())
        .thenAnswer((_) => Stream.value([buildEntry()]));
    await pumpCatalog(tester);

    // Act
    await tester.enterText(find.byType(TextField), 'pisco');
    await tester.pumpAndSettle();

    // Assert
    expect(find.byType(CatalogNotice), findsNothing);
  });

  testWidgets('ADR-0002 rule 5: should keep the list when a lookup fails', (
    tester,
  ) async {
    // Arrange
    when(() => repository.watchCatalog()).thenAnswer(
      (_) => Stream.value([
        buildEntry(product: buildProduct(name: 'Cerveza Pilsen 650ml')),
      ]),
    );
    when(() => repository.findByBarcode(any())).thenAnswer(
      (_) async => const Error(
        AppError.persistence(
          message: 'La base de datos está ocupada.',
          code: '5',
          context: null,
        ),
      ),
    );
    await pumpCatalog(tester);

    // Act
    await tester.enterText(find.byType(TextField), '123');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    // Assert
    // The notice is persistent and the products are still there. At a counter with
    // customers waiting, a screen that blanks is worse than one with a warning.
    expect(find.text('La base de datos está ocupada.'), findsOneWidget);
    expect(find.byType(CatalogNotice), findsOneWidget);
    expect(inTable(find.text('Cerveza Pilsen 650ml')), findsOneWidget);
  });

  testWidgets('BR-113: should show the catalog read-only to the assistant', (
    tester,
  ) async {
    // Arrange
    when(() => repository.watchCatalog()).thenAnswer(
      (_) => Stream.value([
        buildEntry(product: buildProduct(name: 'Ron Cartavio 750ml')),
      ]),
    );

    // Act
    await pumpCatalog(tester, canEdit: false);

    // Assert
    // She still sees every product and its price; she only loses the ways to
    // change them (decided 2026-12-09).
    expect(inPane(find.text('Ron Cartavio 750ml')), findsOneWidget);
    expect(find.text(CatalogStrings.newProduct), findsNothing);
    expect(find.text(CatalogStrings.bulkLoad), findsNothing);
    expect(find.text(CatalogStrings.manageCategories), findsNothing);
    expect(find.text(CatalogStrings.editProduct), findsNothing);
    expect(find.text(CatalogStrings.deactivateProduct), findsNothing);
  });

  testWidgets('BR-114: should explain an empty pending review filter', (
    tester,
  ) async {
    // Arrange
    when(() => repository.watchCatalog())
        .thenAnswer((_) => Stream.value([buildEntry()]));
    await pumpCatalog(tester);

    // Act
    await tester.tap(find.text('Por revisar · 0'));
    await tester.pumpAndSettle();

    // Assert
    expect(inTable(find.text(CatalogStrings.emptyFilter)), findsOneWidget);

    // With something typed, the usual "no match" sentence.
    await tester.enterText(find.byType(TextField), 'zzzz');
    await tester.pumpAndSettle();
    expect(
      inTable(find.text('Ningún producto coincide con "zzzz".')),
      findsOneWidget,
    );
    expect(find.text(CatalogStrings.emptyFilter), findsNothing);
  });

  testWidgets('BR-114: should give the assistant the same filter and count', (
    tester,
  ) async {
    // Arrange
    when(() => repository.watchCatalog()).thenAnswer(
      (_) => Stream.value([
        buildEntry(
          product: buildProduct(id: 'a', name: 'Cerveza Pilsen'),
        ),
        buildEntry(
          product: buildProduct(
            id: 'b',
            name: 'Ron nuevo',
            pendingReview: true,
          ),
        ),
      ]),
    );
    await pumpCatalog(tester, canEdit: false);

    // Act
    await tester.tap(find.text('Por revisar · 1'));
    await tester.pumpAndSettle();

    // Assert
    expect(inTable(find.text('Ron nuevo')), findsOneWidget);
    expect(find.text('Cerveza Pilsen'), findsNothing);
  });

  testWidgets('BR-114: should label a product pending review, active or not', (
    tester,
  ) async {
    // Arrange
    when(() => repository.watchCatalog()).thenAnswer(
      (_) => Stream.value([
        buildEntry(
          product: buildProduct(
            id: 'a',
            name: 'Ron nuevo',
            pendingReview: true,
          ),
        ),
        buildEntry(
          product: buildProduct(
            id: 'b',
            name: 'Pisco nuevo',
            isActive: false,
            pendingReview: true,
          ),
        ),
        buildEntry(
          product: buildProduct(id: 'c', name: 'Cerveza Pilsen'),
        ),
      ]),
    );
    await pumpCatalog(tester);

    Finder row(String id) => find.byKey(ValueKey(id));
    Finder labelIn(Finder where) =>
        find.descendant(of: where, matching: find.text('Por revisar'));

    // Assert — the table.
    expect(labelIn(row('a')), findsOneWidget);
    expect(labelIn(row('b')), findsOneWidget);
    expect(labelIn(row('c')), findsNothing);

    // Assert — the pane, one product at a time.
    for (final (name, matcher) in [
      ('Ron nuevo', findsOneWidget),
      ('Pisco nuevo', findsOneWidget),
      ('Cerveza Pilsen', findsNothing),
    ]) {
      await tester.tap(inTable(find.text(name)));
      await tester.pumpAndSettle();
      expect(inPane(find.text(name)), findsOneWidget);
      expect(inPane(find.text('Por revisar')), matcher, reason: name);
    }
  });

  testWidgets('BR-114: should show the assistant the same label', (
    tester,
  ) async {
    // Arrange
    when(() => repository.watchCatalog()).thenAnswer(
      (_) => Stream.value([
        buildEntry(product: buildProduct(pendingReview: true)),
      ]),
    );

    // Act
    await pumpCatalog(tester, canEdit: false);

    // Assert
    expect(inTable(find.text('Por revisar')), findsOneWidget);
    expect(inPane(find.text('Por revisar')), findsOneWidget);
  });

  group('the actions of the pane (ADR-0038)', () {
    void shows({bool isActive = true, bool isReturnable = false}) =>
        when(() => repository.watchCatalog()).thenAnswer(
          (_) => Stream.value([
            buildEntry(
              product: buildProduct(
                isActive: isActive,
                isReturnable: isReturnable,
                isChillable: !isReturnable,
              ),
              // A returnable has only its deposit, and is never chilled.
              packagings: [
                if (isReturnable)
                  buildPackaging(
                    type: PackagingType.sale,
                    barcode: null,
                    chilledSurcharge: null,
                  )
                else
                  buildPackaging(),
              ],
            ),
          ]),
        );

    /// Where the button [label] is, after checking that it is inside the pane
    /// and that its label is read whole, on one line.
    Rect buttonRect(WidgetTester tester, String label) {
      final text = inPane(find.text(label));
      final button = tester.getRect(
        find.ancestor(of: text, matching: find.bySubtype<ButtonStyleButton>()),
      );
      final pane = tester.getRect(find.byType(CatalogDetailPane));
      expect(pane.left, lessThanOrEqualTo(button.left), reason: label);
      expect(pane.right, greaterThanOrEqualTo(button.right), reason: label);
      expect(pane.bottom, greaterThanOrEqualTo(button.bottom), reason: label);
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: text, matching: find.byType(RichText)),
      );
      expect(paragraph.didExceedMaxLines, isFalse, reason: label);
      final lines = paragraph
          .getBoxesForSelection(
            TextSelection(baseOffset: 0, extentOffset: label.length),
          )
          .map((box) => box.top)
          .toSet();
      expect(lines, hasLength(1), reason: label);
      return button;
    }

    testWidgets('BR-110, BR-113: the administrator should see Contar and '
        'Registrar salida above, Editar and Desactivar below', (tester) async {
      // Arrange
      await loadAppFont(tester);
      shows();

      // Act
      await pumpCatalog(tester);

      // Assert: an overflow at 1366×768 would have failed the pump.
      final count = buttonRect(tester, 'Contar');
      final exit = buttonRect(tester, 'Registrar salida');
      final edit = buttonRect(tester, 'Editar');
      final deactivate = buttonRect(tester, 'Desactivar');
      expect({
        count.height,
        exit.height,
        edit.height,
        deactivate.height,
      }, hasLength(1));
      expect(count.top, exit.top);
      expect(count.right, lessThan(exit.left));
      expect(count.bottom, lessThan(edit.top));
      expect(edit.top, deactivate.top);
      expect(edit.right, lessThan(deactivate.left));
      // Editar, filled, keeps what Desactivar leaves.
      expect(
        inPane(find.widgetWithText(FilledButton, 'Editar')),
        findsOneWidget,
      );
      expect(edit.width, greaterThan(deactivate.width));
      for (final label in ['Contar', 'Registrar salida', 'Desactivar']) {
        expect(
          inPane(find.widgetWithText(OutlinedButton, label)),
          findsOneWidget,
          reason: label,
        );
      }
    });

    testWidgets('BR-62, BR-65: an inactive product should have only Editar '
        'and Reactivar', (tester) async {
      // Arrange
      await loadAppFont(tester);
      shows(isActive: false);

      // Act
      await pumpCatalog(tester);

      // Assert
      final edit = buttonRect(tester, 'Editar');
      final reactivate = buttonRect(tester, 'Reactivar');
      expect(edit.top, reactivate.top);
      expect(edit.right, lessThan(reactivate.left));
      expect(inPane(find.bySubtype<ButtonStyleButton>()), findsNWidgets(2));
    });

    testWidgets('BR-62: a returnable should have Registrar salida', (
      tester,
    ) async {
      // Arrange
      shows(isReturnable: true);

      // Act
      await pumpCatalog(tester);

      // Assert
      expect(inPane(find.text('Registrar salida')), findsOneWidget);
    });

    testWidgets('BR-113: the assistant should see none of them', (
      tester,
    ) async {
      // Arrange
      shows();

      // Act
      await pumpCatalog(tester, canEdit: false);

      // Assert
      expect(inPane(find.bySubtype<ButtonStyleButton>()), findsNothing);
      expect(inPane(find.byType(Divider)), findsNothing);
    });
  });

  group('Registrar salida (BR-62)', () {
    setUpAll(() => registerFallbackValue(StockExitType.shrinkage));

    void exitAnswers(Result<int, AppError> result) => when(
      () => repository.recordStockExit(
        productId: any(named: 'productId'),
        type: any(named: 'type'),
        units: any(named: 'units'),
        reason: any(named: 'reason'),
        amount: any(named: 'amount'),
        userId: any(named: 'userId'),
      ),
    ).thenAnswer((_) async => result);

    /// Opens the dialog, fills a paid external withdrawal and saves it.
    Future<void> record(WidgetTester tester) async {
      await tester.tap(inPane(find.text('Registrar salida')));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<StockExitType>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salida externa').last);
      await tester.pumpAndSettle();
      for (final (label, text) in [
        ('Unidades que salen', '3'),
        ('Motivo', 'Para la fiesta del vecino'),
        ('Cobrado en efectivo (S/, opcional)', '12.50'),
      ]) {
        await tester.enterText(find.widgetWithText(TextFormField, label), text);
      }
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
    }

    setUp(
      () => when(() => repository.watchCatalog()).thenAnswer(
        (_) =>
            Stream.value([buildEntry(product: buildProduct(currentStock: 8))]),
      ),
    );

    testWidgets('an exit that is saved should go to the product as typed, '
        'close the dialog and say the stock left', (tester) async {
      // Arrange
      exitAnswers(const Success(5));
      await pumpCatalog(tester);

      // Act
      await record(tester);

      // Assert
      verify(
        () => repository.recordStockExit(
          productId: 'prod-1',
          type: StockExitType.externalWithdrawal,
          units: 3,
          reason: 'Para la fiesta del vecino',
          amount: 1250,
          userId: 'user-admin',
        ),
      ).called(1);
      expect(find.byType(AlertDialog), findsNothing);
      expect(
        find.text(
          'Salida registrada. Stock de Cerveza Pilsen 650ml retornable: 5 '
          'unidades. Entraron S/ 12.50 a la caja.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('ADR-0039: a failing save should keep the dialog open with the '
        'error, and the stock as it was', (tester) async {
      // Arrange
      exitAnswers(
        const Error(
          AppError.business(message: 'No se pudo.', code: null, context: 'x'),
        ),
      );
      await pumpCatalog(tester);

      // Act
      await record(tester);

      // Assert
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('No se pudo.'), findsOneWidget);
      expect(
        inPane(find.text('8 unidades', findRichText: true)),
        findsOneWidget,
      );
    });
  });

  group('Contar (BR-65)', () {
    void shows({bool isActive = true}) => when(() => repository.watchCatalog())
        .thenAnswer(
          (_) => Stream.value([
            buildEntry(
              product: buildProduct(currentStock: 8, isActive: isActive),
            ),
          ]),
        );

    final countButton = inPane(
      find.widgetWithText(OutlinedButton, CatalogStrings.countProduct),
    );

    testWidgets('BR-113: the assistant should not see it', (tester) async {
      // Arrange
      shows();

      // Act
      await pumpCatalog(tester, canEdit: false);

      // Assert
      expect(find.text(CatalogStrings.countProduct), findsNothing);
    });

    testWidgets('ADR-0038: an inactive product should not have it', (
      tester,
    ) async {
      // Arrange
      shows(isActive: false);

      // Act
      await pumpCatalog(tester);

      // Assert
      expect(
        inPane(find.text(CatalogStrings.reactivateProduct)),
        findsOneWidget,
      );
      expect(find.text(CatalogStrings.countProduct), findsNothing);
    });

    testWidgets('BR-65: only an active pack merchandise arrives in should have '
        'a field', (tester) async {
      // Arrange
      Packaging pack(
        String name,
        int factor, {
        PackagingType type = PackagingType.both,
        bool isActive = true,
      }) => buildPackaging(
        id: name,
        name: name,
        factor: factor,
        type: type,
        isActive: isActive,
        barcode: null,
        isDefault: false,
      );
      when(() => repository.watchCatalog()).thenAnswer(
        (_) => Stream.value([
          buildEntry(
            packagings: [
              buildPackaging(),
              pack('Tira x3', 3, type: PackagingType.sale),
              pack('Six-pack', 6),
              pack('Jaba x12', 12, isActive: false),
            ],
          ),
        ]),
      );
      await pumpCatalog(tester);

      // Act
      await tester.tap(countButton);
      await tester.pumpAndSettle();

      // Assert
      Finder inDialog(Finder finder) =>
          find.descendant(of: find.byType(AlertDialog), matching: finder);
      expect(inDialog(find.byType(TextFormField)), findsNWidgets(2));
      expect(inDialog(find.text('Six-pack')), findsOneWidget);
      expect(
        inDialog(find.text(CatalogStrings.looseUnitsLabel)),
        findsOneWidget,
      );
    });

    testWidgets('a count that is saved should go to the product, close the '
        'dialog and say the product by name', (tester) async {
      // Arrange
      shows();
      when(() => repository.recordStocktake('prod-1', 30))
          .thenAnswer((_) async => const Success(22));
      await pumpCatalog(tester);
      await tester.tap(countButton);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextFormField),
        ),
        '30',
      );

      // Act
      await tester.tap(find.text(CatalogStrings.saveStocktake));
      await tester.pumpAndSettle();

      // Assert
      verify(() => repository.recordStocktake('prod-1', 30)).called(1);
      expect(find.byType(AlertDialog), findsNothing);
      expect(
        find.text(
          AppStrings.replace(CatalogStrings.stocktakeSaved, {
            'name': 'Cerveza Pilsen 650ml retornable',
            'count': '30',
          }),
        ),
        findsOneWidget,
      );
    });

    testWidgets('ADR-0039: a failing save should keep the dialog open with the '
        'error, and the stock as it was', (tester) async {
      // Arrange
      shows();
      when(() => repository.recordStocktake(any(), any())).thenAnswer(
        (_) async => const Error(
          AppError.business(message: 'No se pudo.', code: null, context: 'x'),
        ),
      );
      await pumpCatalog(tester);
      await tester.tap(countButton);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextFormField),
        ),
        '30',
      );

      // Act
      await tester.tap(find.text(CatalogStrings.saveStocktake));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('No se pudo.'), findsOneWidget);
      expect(
        inPane(find.text('8 unidades', findRichText: true)),
        findsOneWidget,
      );
    });
  });

  // Last on purpose: a loaded font stays loaded for the tests after it, and the
  // others are written against the test font.
  testWidgets(
    'BR-114: should fit the label beside Permite frío on the store PC',
    (tester) async {
      // Arrange — the app's own font: the test font is much wider.
      for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
        final bytes = await tester.runAsync(
          File('assets/fonts/archivo/Archivo-$weight.ttf').readAsBytes,
        );
        await (FontLoader(
          'Archivo',
        )..addFont(Future.value(ByteData.sublistView(bytes!)))).load();
      }
      when(() => repository.watchCatalog()).thenAnswer(
        (_) => Stream.value([
          buildEntry(product: buildProduct(id: 'a', pendingReview: true)),
          buildEntry(
            product: buildProduct(
              id: 'b',
              isActive: false,
              pendingReview: true,
            ),
          ),
        ]),
      );

      // Act
      await pumpCatalog(tester);

      // Assert
      for (final (id, labels) in [
        ('a', ['Por revisar', CatalogStrings.chillable]),
        (
          'b',
          ['Por revisar', CatalogStrings.inactive, CatalogStrings.chillable],
        ),
      ]) {
        final row = find.byKey(ValueKey(id));
        final chips = find.descendant(
          of: row,
          matching: find.byType(ProductChips),
        );
        final rowRect = tester.getRect(row);
        final cell = AppSpacing.cellPadding.deflateRect(
          tester.getRect(
            find.ancestor(of: chips, matching: find.byType(Padding)).first,
          ),
        );

        final rects = <Rect>[];
        for (final label in labels) {
          final text = find.descendant(of: row, matching: find.text(label));
          final chip = tester.getRect(
            find.ancestor(of: text, matching: find.byType(InfoChip)),
          );
          expect(chip.top, greaterThanOrEqualTo(rowRect.top), reason: label);
          expect(chip.bottom, lessThanOrEqualTo(rowRect.bottom), reason: label);
          expect(chip.left, greaterThanOrEqualTo(cell.left), reason: label);
          expect(chip.right, lessThanOrEqualTo(cell.right), reason: label);
          // Read whole, on one line of its own.
          final paragraph = tester.renderObject<RenderParagraph>(text);
          expect(
            paragraph.size.width,
            greaterThanOrEqualTo(
              paragraph.getMaxIntrinsicWidth(double.infinity),
            ),
            reason: label,
          );
          rects.add(chip);
        }
        // In reading order: the next pill is further right, or a line below.
        for (var i = 1; i < rects.length; i++) {
          final previous = rects[i - 1];
          final next = rects[i];
          expect(
            next.top >= previous.bottom || next.left >= previous.right,
            isTrue,
            reason: '${labels[i - 1]} before ${labels[i]}',
          );
        }
      }
    },
  );
}
