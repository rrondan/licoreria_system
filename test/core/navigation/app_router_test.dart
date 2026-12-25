import 'dart:async';
import 'dart:ui' show AppExitResponse;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart' hide LicensePage;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:licoreria_system/core/auth/administrator_pin.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/user_role.dart';
import 'package:licoreria_system/core/cash/selling_status.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_theme.dart';
import 'package:licoreria_system/core/design_system/widgets/choice_button.dart';
import 'package:licoreria_system/core/design_system/widgets/filter_pill.dart';
import 'package:licoreria_system/core/di/injection.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/license/license_status.dart';
import 'package:licoreria_system/core/navigation/app_router.dart';
import 'package:licoreria_system/core/navigation/app_shell.dart';
import 'package:licoreria_system/core/navigation/needs_administrator_screen.dart';
import 'package:licoreria_system/core/navigation/user_menu.dart';
import 'package:licoreria_system/core/store/store_presence.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/backup/presentation/bloc/backup_bloc.dart';
import 'package:licoreria_system/features/backup/presentation/pages/backup_status_entry.dart';
import 'package:licoreria_system/features/cash/presentation/bloc/cash_session_bloc.dart';
import 'package:licoreria_system/features/cash/presentation/pages/cash_page.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product_with_packagings.dart';
import 'package:licoreria_system/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/quick_add_product_usecase.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/record_stock_exit_usecase.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/record_stocktake_usecase.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/save_product_usecase.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/set_product_active_usecase.dart';
import 'package:licoreria_system/features/catalog/presentation/bloc/catalog_bloc.dart';
import 'package:licoreria_system/features/catalog/presentation/bloc/product_form_bloc.dart';
import 'package:licoreria_system/features/catalog/presentation/bloc/quick_add_bloc.dart';
import 'package:licoreria_system/features/catalog/presentation/pages/product_form_page.dart';
import 'package:licoreria_system/features/catalog/presentation/pages/quick_add_page.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/widgets.dart';
import 'package:licoreria_system/features/license/presentation/bloc/license_bloc.dart';
import 'package:licoreria_system/features/license/presentation/pages/license_page.dart';
import 'package:licoreria_system/features/printing/presentation/bloc/print_queue_bloc.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';
import 'package:licoreria_system/features/purchases/domain/usecases/record_purchase_usecase.dart';
import 'package:licoreria_system/features/purchases/domain/usecases/save_supplier_usecase.dart';
import 'package:licoreria_system/features/purchases/presentation/bloc/purchase_bloc.dart';
import 'package:licoreria_system/features/purchases/presentation/bloc/suppliers_bloc.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart.dart';
import 'package:licoreria_system/features/sales/domain/entities/recorded_sale.dart';
import 'package:licoreria_system/features/sales/domain/usecases/record_sale_usecase.dart';
import 'package:licoreria_system/features/sales/presentation/bloc/sale_bloc.dart';
import 'package:licoreria_system/features/sales/presentation/pages/sale_page.dart';
import 'package:licoreria_system/features/store/constants/store_strings.dart';
import 'package:licoreria_system/features/store/domain/usecases/save_store_usecase.dart';
import 'package:licoreria_system/features/store/presentation/bloc/store_bloc.dart';
import 'package:licoreria_system/features/store/presentation/pages/store_setup_page.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/presentation/bloc/sign_in_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/cash_mocks.dart';
import '../../support/catalog_fixtures.dart';
import '../../support/license_fixtures.dart';
import '../../support/license_mocks.dart';
import '../../support/purchases_fixtures.dart';
import '../../support/purchases_mocks.dart';
import '../../support/sales_fixtures.dart';
import '../../support/sales_mocks.dart';
import '../../support/store_fixtures.dart';
import '../../support/store_mocks.dart';
import '../../support/user_fixtures.dart';
import '../../support/users_mocks.dart';
import '../../support/widget_host.dart';

/// `buildAppRouter` — ADR-0013, and since Phase 2 the sign-in redirect of
/// BR-111.
///
/// Asserts the route *tree*, not the pages: with `context.go`, the page stack
/// is built from the matched routes, so a sub-screen declared as a sibling of
/// `/` ends up alone on the stack with no back button. That shipped once and
/// stranded the shopkeeper in quick add and category management (first Windows
/// walkthrough, 2026-12-08). Matching against the real configuration catches it
/// without mounting pages that resolve their BLoCs from the DI container.
void main() {
  // Before the first router, which would start the app's own binding.
  TestWidgetsFlutterBinding.ensureInitialized();
  final router = buildAppRouter(CurrentUser(), _setUp);

  List<String> matchedPaths(String location) =>
      _paths(router.configuration.findMatch(Uri.parse(location)).matches);

  group('catalog sub-screens stack on top of the catalog, in its tab', () {
    const subScreens = {
      '/products/new': 'products/new',
      '/products/new?barcode=7750000000001': 'products/new',
      '/products/0190a1b2-0000-7000-8000-000000000001/edit':
          'products/:id/edit',
      '/categories': 'categories',
      '/bulk-load': 'bulk-load',
      '/users': 'users',
      '/printer': 'printer',
      '/store': 'store',
      '/backup': 'backup',
      '/license': 'license',
      '/reports': 'reports',
    };

    for (final MapEntry(key: location, value: routePath)
        in subScreens.entries) {
      test('should put the catalog under $location so it can pop back', () {
        // Act
        final paths = matchedPaths(location);

        // Assert
        expect(paths, ['/', routePath]);
      });
    }
  });

  test('should stack quick add from a sale on top of the sale (BR-93)', () {
    // Act
    final paths = matchedPaths('/sale/new-product?barcode=7750000000001');

    // Assert
    // Under the sale, not the catalog: it pops back to the cart.
    expect(paths, ['/sale', 'new-product']);
  });

  test('should stack Proveedores on top of the purchase, in its tab, so it '
      'pops back to the purchase (BR-127)', () {
    // Act
    final paths = matchedPaths('/purchases/suppliers');

    // Assert
    expect(paths, ['/purchases', 'suppliers']);
  });

  _redirectTests();
  _restrictedTests();
  _catalogViewTests();
  _purchaseTests();

  // ADR-0013: Venta, Caja, Ventas (2026-12-11), Clientes (2026-12-12) and
  // Compras (2026-12-16) are tabs of the shell, not screens over the catalog,
  // so each is the root of its own stack.
  test('should put each tab but the catalog at the root of its own '
      'stack', () {
    expect(matchedPaths('/sale'), ['/sale']);
    expect(matchedPaths('/cash'), ['/cash']);
    expect(matchedPaths('/sales'), ['/sales']);
    expect(matchedPaths('/customers'), ['/customers']);
    expect(matchedPaths('/purchases'), ['/purchases']);
  });

  test('should put every signed-in screen inside the shell', () {
    for (final location in [
      '/',
      '/sale',
      '/cash',
      '/sales',
      '/customers',
      '/purchases',
      '/purchases/suppliers',
      '/categories',
    ]) {
      final matches = router.configuration
          .findMatch(Uri.parse(location))
          .matches;
      expect(matches.single, isA<ShellRouteMatch>(), reason: location);
    }
    expect(
      router.configuration.findMatch(Uri.parse('/sign-in')).matches.single,
      isNot(isA<ShellRouteMatch>()),
    );
  });

  test('should match the catalog alone at the root', () {
    // Act
    final paths = matchedPaths('/');

    // Assert
    expect(paths, ['/']);
  });
}

final _setUp = StorePresence(isSetUp: true);
final _noStore = StorePresence(isSetUp: false);

void _redirectTests() {
  group('BR-111: nothing opens until someone signs in', () {
    test('should send a signed-out user from the catalog to sign-in', () {
      expect(appRedirect(CurrentUser(), _setUp, '/'), '/sign-in');
      expect(appRedirect(CurrentUser(), _setUp, '/products/new'), '/sign-in');
      expect(appRedirect(CurrentUser(), _setUp, '/users'), '/sign-in');
      expect(appRedirect(CurrentUser(), _setUp, '/license'), '/sign-in');
    });

    test('should let a signed-out user reach the signed-out screens', () {
      for (final location in signedOutLocations) {
        expect(appRedirect(CurrentUser(), _setUp, location), isNull);
      }
    });

    test('should send a signed-in user away from them', () {
      for (final location in ['/sign-in', '/setup/store', '/recover']) {
        expect(appRedirect(signedInAdmin(), _setUp, location), '/');
      }
      expect(appRedirect(signedInAdmin(), _setUp, '/categories'), isNull);
    });
  });

  group('F10: the first-run setup', () {
    test('should start on the store while there is none, and let her come '
        'back to it', () {
      expect(appRedirect(CurrentUser(), _noStore, '/setup'), '/setup/store');
      expect(appRedirect(CurrentUser(), _noStore, '/setup/store'), isNull);
      expect(appRedirect(CurrentUser(), _setUp, '/setup'), isNull);
      expect(appRedirect(CurrentUser(), _setUp, '/setup/store'), isNull);
    });

    test('should not ask for the store before signing in, once there are '
        'users', () {
      expect(appRedirect(CurrentUser(), _noStore, '/'), '/sign-in');
      expect(appRedirect(CurrentUser(), _noStore, '/sign-in'), isNull);
    });

    test('should end on the printer, for her to choose it', () {
      expect(appRedirect(signedInAdmin(), _setUp, '/setup'), setupEndLocation);
      expect(appRedirect(signedInAssistant(), _setUp, '/setup'), '/');
      final router = buildAppRouter(CurrentUser(), _setUp);
      final match = router.configuration.findMatch(Uri.parse(setupEndLocation));
      expect(_paths(match.matches), ['/', 'printer']);
    });

    test('BR-75: should offer to open the cash session on any entry but the '
        'one that ends the setup', () {
      // Arrange — the shell's own builder, called directly: mounting it would
      // resolve the pages' BLoCs from `getIt`.
      final shell = buildAppRouter(
        CurrentUser(),
        _setUp,
      ).configuration.routes.whereType<StatefulShellRoute>().single;
      bool offersToOpenAt(String location) {
        final state = _MockRouterState();
        when(() => state.uri).thenReturn(Uri.parse(location));
        final page = shell.builder!(
          _MockBuildContext(),
          state,
          _MockNavigationShell(),
        ) as AppShell;
        return (page.cashStatus as CashStatusEntry).offersToOpen;
      }

      // Assert
      expect(offersToOpenAt(setupEndLocation), isFalse);
      expect(offersToOpenAt('/printer'), isTrue);
      expect(offersToOpenAt('/'), isTrue);
    });

    test('BR-121: should ask the administrator for the store there is not, '
        'and let the assistant sell meanwhile', () {
      for (final location in ['/', '/sale', '/sign-in', '/setup']) {
        expect(
          appRedirect(signedInAdmin(), _noStore, location),
          '/setup/store',
          reason: location,
        );
      }
      expect(appRedirect(signedInAdmin(), _noStore, '/setup/store'), isNull);
      expect(appRedirect(signedInAssistant(), _noStore, '/sale'), isNull);
      expect(appRedirect(signedInAssistant(), _noStore, '/sign-in'), '/');
      expect(appRedirect(signedInAssistant(), _noStore, '/setup/store'), '/');
    });
  });

  group('BR-121: the administrator is asked for the missing store', () {
    late CurrentUser currentUser;
    late StorePresence presence;
    late GoRouter router;

    setUp(() {
      currentUser = signedInAdmin();
      presence = StorePresence(isSetUp: false);
      router = buildAppRouter(currentUser, presence);
      final store = MockStoreRepository();
      when(store.watchSettings)
          .thenAnswer((_) => Stream.value(buildStoreSettings()));
      final users = MockUsersRepository();
      when(users.watchUsers).thenAnswer(
        (_) => Stream.value([
          buildUser(),
          buildUser(
            id: 'user-assistant',
            name: 'Luis',
            role: UserRole.assistant,
          ),
        ]),
      );
      getIt
        ..registerFactory(
          () =>
              StoreBloc(store, SaveStoreUseCase(store, currentUser, presence)),
        )
        ..registerFactory(() => SignInBloc(users, MockSignInUseCase()));
    });

    tearDown(() {
      getIt
        ..unregister<StoreBloc>()
        ..unregister<SignInBloc>();
      router.dispose();
    });

    Future<void> pumpApp(WidgetTester tester) async {
      tester.view
        ..physicalSize = storeScreen
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
      );
      await tester.pumpAndSettle();
      expect(find.text(StoreStrings.missingSubtitle), findsOneWidget);
    }

    testWidgets('"Cambiar usuario" should lead to the sign-in, for the '
        'assistant to sell meanwhile', (tester) async {
      // Arrange
      await pumpApp(tester);

      // Act
      await tester.tap(find.text(AppStrings.switchUser));
      await tester.pumpAndSettle();

      // Assert
      expect(currentUser.isSignedIn, isFalse);
      expect(find.text(UsersStrings.signInTitle), findsOneWidget);
      expect(find.text('Luis'), findsOneWidget);
    });

    testWidgets('BR-75: saving it is not the first-run setup, so the app '
        'should offer to open the cash session', (tester) async {
      // Arrange
      await pumpApp(tester);
      presence.isSetUp = true;

      // Act — read before the next frame, which would build the whole shell.
      tester.widget<StoreSetupPage>(find.byType(StoreSetupPage)).onSaved();
      final location = router.routeInformationProvider.value.uri.path;

      // Assert
      expect(location, '/printer');
      expect(appRedirect(currentUser, presence, location), isNull);
    });
  });
}

void _purchaseTests() {
  group('Compras in the whole app', () {
    late CurrentUser currentUser;
    late GoRouter router;
    late _CatalogInMemory catalog;
    late MockRecordSaleUseCase recordSale;
    late FakeLicensing licensing;

    setUpAll(
      () => registerFallbackValue(
        const RecordSaleParams(change: 0, cart: Cart(), payments: []),
      ),
    );

    setUp(() {
      currentUser = signedInAssistant();
      recordSale = MockRecordSaleUseCase();
      router = buildAppRouter(currentUser, StorePresence(isSetUp: true));
      catalog = _CatalogInMemory([buildEntry()]);
      final repository = catalog.repository;

      final backup = _MockBackupBloc();
      when(() => backup.state).thenReturn(const BackupState.loading());
      final prints = _MockPrintQueueBloc();
      when(() => prints.state).thenReturn(const PrintQueueState.loading());
      final cash = MockCashSessionBloc();
      when(() => cash.state).thenReturn(const CashSessionState.loading());
      final users = MockUsersRepository();
      when(users.watchUsers).thenAnswer((_) => Stream.value([buildUser()]));

      licensing = FakeLicensing();
      final licenses = MockLicenseRepository();
      when(licenses.readPcCode)
          .thenAnswer((_) async => const Success(testPcCode));
      when(licenses.watchStatus).thenAnswer((_) => licensing.watchStatus());

      final sales = MockSalesRepository();
      when(sales.watchSellablePackagings)
          .thenAnswer((_) => Stream.value([pilsenBottle(), rum()]));
      when(sales.watchSellingStatus)
          .thenAnswer((_) => Stream.value(const SellingStatus.open()));

      final purchases = MockPurchasesRepository();
      when(purchases.watchPurchasableProducts).thenAnswer(
        (_) => Stream.value([
          buildPurchasableProduct(
            name: 'Ron Cartavio 750ml',
            packagings: [buildPurchasablePackaging(barcode: '7751234000011')],
          ),
          // Bought by the crate, which carries 12 empty bottles (BR-31).
          buildPurchasableProduct(
            id: 'prod-pilsen',
            name: 'Cerveza Pilsen 650ml',
            packagings: [
              buildPurchasablePackaging(
                id: 'pack-pilsen-crate',
                name: 'Jaba x12',
                factor: 12,
                barcode: '7750182000123',
                returnables: const {'prod-bottle': 12},
              ),
            ],
          ),
          buildPurchasableProduct(
            id: 'prod-bottle',
            name: 'Botella 650ml retornable',
            packagings: [
              buildPurchasablePackaging(
                id: 'pack-bottle',
                barcode: null,
                isPurchaseType: false,
              ),
            ],
          ),
        ]),
      );
      final suppliers = MockSuppliersRepository();
      when(suppliers.watchSuppliers)
          .thenAnswer((_) => Stream.value([buildSupplier(ruc: '20000000001')]));
      final administratorPin = MockAdministratorPin();
      when(administratorPin.activeAdministrator)
          .thenAnswer((_) async => Success(buildUser()));
      when(
        () => administratorPin.authorize(
          administratorId: 'user-admin',
          pin: '1234',
        ),
      ).thenAnswer(
        (_) async => Success(AdministratorAuthorization.forTesting()),
      );

      getIt
        ..registerFactory(
          () => CatalogBloc(
            repository,
            SetProductActiveUseCase(repository, currentUser),
            RecordStocktakeUseCase(repository, currentUser),
            RecordStockExitUseCase(repository, currentUser, FakeLicensing()),
          ),
        )
        ..registerFactory(
          () => ProductFormBloc(
            repository,
            SaveProductUseCase(repository, currentUser),
          ),
        )
        ..registerFactory(
          () => QuickAddBloc(
            repository,
            QuickAddProductUseCase(
              repository,
              SaveProductUseCase(repository, currentUser),
              currentUser,
            ),
            SetProductActiveUseCase(repository, currentUser),
          ),
        )
        ..registerFactory(() => SaleBloc(sales, recordSale, licensing))
        ..registerFactory(() => LicenseBloc(licenses, MockLoadLicenseUseCase()))
        ..registerFactory<BackupBloc>(() => backup)
        ..registerFactory<PrintQueueBloc>(() => prints)
        ..registerFactory<CashSessionBloc>(() => cash)
        ..registerFactory(() => SignInBloc(users, MockSignInUseCase()))
        ..registerFactory(
          () => PurchaseBloc(
            purchases,
            currentUser,
            administratorPin,
            RecordPurchaseUseCase(purchases, currentUser),
            suppliers,
            SaveSupplierUseCase(suppliers, currentUser),
          ),
        )
        ..registerFactory(
          () => SuppliersBloc(
            suppliers,
            SaveSupplierUseCase(suppliers, currentUser),
          ),
        );
    });

    tearDown(() async {
      await getIt.unregister<CatalogBloc>();
      await getIt.unregister<ProductFormBloc>();
      await getIt.unregister<BackupBloc>();
      await getIt.unregister<PrintQueueBloc>();
      await getIt.unregister<CashSessionBloc>();
      await getIt.unregister<SignInBloc>();
      await getIt.unregister<SaleBloc>();
      await getIt.unregister<LicenseBloc>();
      await getIt.unregister<QuickAddBloc>();
      await getIt.unregister<PurchaseBloc>();
      await getIt.unregister<SuppliersBloc>();
      router.dispose();
      await catalog.close();
    });

    Future<void> tap(WidgetTester tester, Finder finder) async {
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> switchUser(WidgetTester tester) async {
      await tap(tester, find.byType(UserMenu));
      await tap(tester, find.text(AppStrings.switchUser));
    }

    // The store's PC: there a click outside a field takes the focus from it. A
    // plain `tester.tap` is a touch on Android, where Flutter leaves it.
    final onWindows = TargetPlatformVariant.only(TargetPlatform.windows);

    Future<void> click(WidgetTester tester, Finder finder) async {
      await tester.tap(finder, kind: PointerDeviceKind.mouse);
      await tester.pumpAndSettle();
    }

    /// The sale's one field, also while another tab hides it.
    bool saleFieldHasFocus(WidgetTester tester) => tester
        .widget<EditableText>(
          find.descendant(
            of: find.byType(SalePage, skipOffstage: false),
            matching: find.byType(EditableText, skipOffstage: false),
            skipOffstage: false,
          ),
        )
        .focusNode
        .hasPrimaryFocus;

    /// The whole app at the store PC's size, open on Compras.
    Future<void> openPurchases(WidgetTester tester) async {
      tester.view
        ..physicalSize = storeScreen
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
      );
      await tester.pumpAndSettle();
      await tap(tester, find.text(AppStrings.tabPurchases));
    }

    Future<void> scanRum(WidgetTester tester) async {
      await tester.enterText(
        find.widgetWithText(TextField, PurchasesStrings.searchHint),
        '7751234000011',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
    }

    Future<void> chooseDemo(WidgetTester tester) async {
      await tap(tester, find.byType(DropdownButton<String?>));
      await tap(
        tester,
        find.text('Distribuidora Demo SAC · RUC 20000000001').last,
      );
    }

    String? chosenSupplier(WidgetTester tester) => tester
        .widget<DropdownButton<String?>>(find.byType(DropdownButton<String?>))
        .value;

    testWidgets('BR-127: back from "Proveedores", the purchase is as she left '
        'it: its lines, its document and its supplier', (tester) async {
      // Arrange — the administrator, with a purchase half written.
      currentUser.signIn(buildUser());
      await openPurchases(tester);
      await scanRum(tester);
      await tap(
        tester,
        find.widgetWithText(ChoiceButton, PurchasesStrings.documentInvoice),
      );
      await tester.enterText(
        find.widgetWithText(TextField, PurchasesStrings.documentNumber),
        'F001-123',
      );
      await chooseDemo(tester);

      // Act — "Proveedores", and back.
      await tap(
        tester,
        find.widgetWithText(OutlinedButton, PurchasesStrings.suppliers),
      );
      expect(
        find.widgetWithText(AppBar, PurchasesStrings.suppliers),
        findsOneWidget,
      );
      expect(find.text('20000000001'), findsOneWidget);
      await tap(tester, find.byType(BackButton));

      // Assert
      expect(find.text('Ron Cartavio 750ml'), findsOneWidget);
      expect(find.text('F001-123'), findsOneWidget);
      expect(chosenSupplier(tester), 'supplier-1');
    });

    testWidgets('BR-113: the authorized assistant reaching "Proveedores" by a '
        'stale route sees it needs the administrator, and back, she is still '
        'authorized with her lines', (tester) async {
      // Arrange — the assistant, authorized, with a line written.
      await openPurchases(tester);
      await tester.enterText(find.byType(TextField), '1234');
      await tester.pump();
      await tap(tester, find.text(PurchasesStrings.authorize));
      await scanRum(tester);

      // Act
      router.go('/purchases/suppliers');
      await tester.pumpAndSettle();

      // Assert — not the list.
      expect(find.text(AppStrings.needsAdministrator), findsOneWidget);
      expect(find.text('20000000001'), findsNothing);

      // Act
      await tap(tester, find.byType(BackButton));

      // Assert
      expect(find.text('Ron Cartavio 750ml'), findsOneWidget);
      expect(
        find.text(
          AppStrings.replace(PurchasesStrings.authorizedBy, {'name': 'Rosa'}),
        ),
        findsOneWidget,
      );
    });

    testWidgets('BR-127: after "Cambiar usuario" the next purchase starts with '
        '"Sin proveedor"', (tester) async {
      // Arrange — the administrator chose a supplier.
      currentUser.signIn(buildUser());
      await openPurchases(tester);
      await chooseDemo(tester);
      expect(chosenSupplier(tester), 'supplier-1');

      // Act — "Cambiar usuario", and she signs in again. With no line there is
      // nothing to ask.
      await switchUser(tester);
      currentUser.signIn(buildUser());
      await tester.pumpAndSettle();
      await tap(tester, find.text(AppStrings.tabPurchases));

      // Assert
      expect(chosenSupplier(tester), isNull);
      expect(find.text(PurchasesStrings.noSupplier), findsOneWidget);
    });

    testWidgets('BR-32: after "Cambiar usuario" the next purchase forgets the '
        'empties typed, and follows "Llegaron"', (tester) async {
      // Arrange — the administrator typed how many empties she handed.
      Finder count() =>
          find.widgetWithText(TextFormField, PurchasesStrings.handedCount);
      String countText() => tester
          .widget<TextField>(
            find.descendant(of: count(), matching: find.byType(TextField)),
          )
          .controller!
          .text;
      Future<void> twoCrates() async {
        await tester.enterText(
          find.widgetWithText(TextField, PurchasesStrings.searchHint),
          '7750182000123',
        );
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.widgetWithText(TextFormField, PurchasesStrings.columnPacks),
          '2',
        );
        await tester.pumpAndSettle();
      }

      currentUser.signIn(buildUser());
      await openPurchases(tester);
      await twoCrates();
      await tester.enterText(count(), '5');
      await tester.pumpAndSettle();
      expect(countText(), '5');

      // Act — "Cambiar usuario", and she signs in again.
      await switchUser(tester);
      await tap(tester, find.text(PurchasesStrings.discardConfirm));
      currentUser.signIn(buildUser());
      await tester.pumpAndSettle();
      await tap(tester, find.text(AppStrings.tabPurchases));

      // Assert
      expect(count(), findsNothing);
      await twoCrates();
      expect(countText(), '24');
    });

    testWidgets('BR-115: a purchase half written by the assistant is gone when '
        'the '
        'administrator signs in, and so is its authorization', (tester) async {
      // Arrange — the assistant, authorized, with a line written.
      tester.view
        ..physicalSize = storeScreen
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
      );
      await tester.pumpAndSettle();
      await tap(tester, find.text(AppStrings.tabPurchases));
      await tester.enterText(find.byType(TextField), '1234');
      await tester.pump();
      await tap(tester, find.text(PurchasesStrings.authorize));
      await tester.enterText(
        find.widgetWithText(TextField, PurchasesStrings.searchHint),
        '7751234000011',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('Ron Cartavio 750ml'), findsOneWidget);

      // Act — "Cambiar usuario", and the administrator signs in.
      await switchUser(tester);
      await tap(tester, find.text(PurchasesStrings.discardConfirm));
      currentUser.signIn(buildUser());
      await tester.pumpAndSettle();
      await tap(tester, find.text(AppStrings.tabPurchases));

      // Assert — an empty purchase, hers, with no authorization.
      expect(find.text(PurchasesStrings.emptyPurchase), findsOneWidget);
      expect(find.text('Ron Cartavio 750ml'), findsNothing);
      expect(
        find.text(
          AppStrings.replace(PurchasesStrings.authorizedBy, {'name': 'Rosa'}),
        ),
        findsNothing,
      );
    });

    final question = find.text(PurchasesStrings.discardQuestionOne);

    testWidgets('BR-115: "Cambiar usuario" asks before it discards a purchase, '
        'from any tab, and "Volver" keeps both', (tester) async {
      // Arrange — a line written, and another tab open.
      currentUser.signIn(buildUser());
      await openPurchases(tester);
      await scanRum(tester);
      await tap(tester, find.text(AppStrings.tabCatalog));

      // Act
      await switchUser(tester);

      // Assert
      expect(question, findsOneWidget);
      expect(currentUser.isSignedIn, isTrue);

      // Act
      await tap(tester, find.text(PurchasesStrings.discardBack));

      // Assert
      expect(currentUser.isSignedIn, isTrue);
      await tap(tester, find.text(AppStrings.tabPurchases));
      expect(find.text('Ron Cartavio 750ml'), findsOneWidget);
    });

    group('BR-115: the search of Compras under the mouse', () {
      final search = find.widgetWithText(
        TextField,
        PurchasesStrings.searchHint,
      );

      bool hasFocus(WidgetTester tester, Finder field) => tester
          .widget<EditableText>(
            find.descendant(of: field, matching: find.byType(EditableText)),
          )
          .focusNode
          .hasPrimaryFocus;

      /// A line written to its cost, whose Enter goes back to the search.
      Future<void> writeLine(WidgetTester tester) async {
        currentUser.signIn(buildUser());
        await openPurchases(tester);
        await scanRum(tester);
        await tester.testTextInput.receiveAction(TextInputAction.next);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.widgetWithText(
            TextFormField,
            PurchasesStrings.columnCostPerPack,
          ),
          '25',
        );
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
        expect(hasFocus(tester, search), isTrue);
      }

      testWidgets('after "Cambiar usuario" and "Volver" the next scan lands '
          'in it', (tester) async {
        // Arrange
        await writeLine(tester);

        // Act
        await click(tester, find.byType(UserMenu));
        await click(tester, find.text(AppStrings.switchUser));
        expect(question, findsOneWidget);
        await click(tester, find.text(PurchasesStrings.discardBack));

        // Assert
        expect(currentUser.isSignedIn, isTrue);
        expect(find.text('Ron Cartavio 750ml'), findsOneWidget);
        expect(hasFocus(tester, search), isTrue);
      }, variant: onWindows);

      for (final (name, label) in [
        ('the document number', PurchasesStrings.documentNumber),
        ('the packs of a line', PurchasesStrings.columnPacks),
        ('the cost of a line', PurchasesStrings.columnCostPerPack),
      ]) {
        testWidgets('a click on $name moves the focus there', (tester) async {
          // Arrange — with an invoice, whose number is asked for.
          await writeLine(tester);
          await click(
            tester,
            find.widgetWithText(ChoiceButton, PurchasesStrings.documentInvoice),
          );
          await click(tester, search);
          expect(hasFocus(tester, search), isTrue);
          final field = find.ancestor(
            of: find.text(label),
            matching: find.byType(TextField),
          );

          // Act
          await click(tester, field);

          // Assert
          expect(hasFocus(tester, field), isTrue);
          expect(hasFocus(tester, search), isFalse);
        }, variant: onWindows);
      }
    });

    testWidgets('ADR-0013: opening Compras again, or another tab, keeps the '
        'purchase, so it does not ask', (tester) async {
      // Arrange
      currentUser.signIn(buildUser());
      await openPurchases(tester);
      await scanRum(tester);

      // Act & Assert
      for (final tab in [AppStrings.tabPurchases, AppStrings.tabCash]) {
        await tap(tester, find.text(tab));
        expect(question, findsNothing);
      }
      await tap(tester, find.text(AppStrings.tabPurchases));
      expect(find.text('Ron Cartavio 750ml'), findsOneWidget);
    });

    group('BR-111: "Cambiar usuario" with a sale half built', () {
      Future<void> scan(WidgetTester tester, String barcode) async {
        await tester.enterText(
          find.widgetWithText(TextField, SalesStrings.searchHint),
          barcode,
        );
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
      }

      Future<void> openSale(WidgetTester tester) async {
        await openPurchases(tester);
        await tap(tester, find.text(AppStrings.tabSale));
      }

      testWidgets('asks before it discards the cart: "Volver" keeps it and the '
          'next scan lands in it, "Descartar" signs out', (tester) async {
        // Arrange
        await openSale(tester);
        await scan(tester, '7751234000011');
        expect(saleFieldHasFocus(tester), isTrue);

        // Act
        await click(tester, find.byType(UserMenu));
        await click(tester, find.text(AppStrings.switchUser));

        // Assert
        expect(find.text(SalesStrings.discardQuestionOne), findsOneWidget);
        expect(currentUser.isSignedIn, isTrue);

        // Act
        await click(tester, find.text(SalesStrings.discardBack));

        // Assert
        expect(currentUser.isSignedIn, isTrue);
        expect(find.text('Ron Cartavio 750ml'), findsOneWidget);
        expect(saleFieldHasFocus(tester), isTrue);

        // Act — with a second line, which the question counts.
        await scan(tester, '7750182000123');
        await switchUser(tester);
        expect(
          find.text(
            AppStrings.replace(SalesStrings.discardQuestion, {'n': '2'}),
          ),
          findsOneWidget,
        );
        await tap(tester, find.text(SalesStrings.discardConfirm));

        // Assert — signed out, and the next user finds it empty.
        expect(currentUser.isSignedIn, isFalse);
        currentUser.signIn(buildUser());
        await tester.pumpAndSettle();
        await tap(tester, find.text(AppStrings.tabSale));
        expect(find.text('Ron Cartavio 750ml'), findsNothing);
        expect(find.text(SalesStrings.emptyCartTitle), findsOneWidget);
      }, variant: onWindows);

      testWidgets('another tab takes the keyboard from the sale, and a click '
          'on its field gives it to that field', (tester) async {
        // Arrange — the administrator, who has Compras' field with no PIN.
        currentUser.signIn(buildUser());
        await openSale(tester);
        await scan(tester, '7751234000011');
        expect(saleFieldHasFocus(tester), isTrue);

        // Act & Assert — Caja has no field: the hidden sale must not hear F1.
        await click(tester, find.text(AppStrings.tabCash));
        expect(saleFieldHasFocus(tester), isFalse);
        await tester.sendKeyEvent(LogicalKeyboardKey.f1);
        await tester.pumpAndSettle();
        expect(find.byType(Dialog), findsNothing);

        // Act & Assert — back on the sale, and from it to Compras' field.
        await click(tester, find.text(AppStrings.tabSale));
        expect(saleFieldHasFocus(tester), isTrue);
        await click(tester, find.text(AppStrings.tabPurchases));
        final search = find.widgetWithText(
          TextField,
          PurchasesStrings.searchHint,
        );
        await click(tester, search);
        expect(
          tester
              .widget<EditableText>(
                find.descendant(
                  of: search,
                  matching: find.byType(EditableText),
                ),
              )
              .focusNode
              .hasPrimaryFocus,
          isTrue,
        );
        expect(saleFieldHasFocus(tester), isFalse);
      }, variant: onWindows);

      testWidgets('BR-93: tapping "Venta" over quick add goes back to the sale '
          'with its cart, and it can charge', (tester) async {
        // Arrange — a product in the cart, and quick add for an unknown code.
        await openSale(tester);
        await scan(tester, '7751234000011');
        await scan(tester, '9990000000110');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
        expect(find.byType(QuickAddPage), findsOneWidget);

        // Act
        await click(tester, find.text(AppStrings.tabSale));

        // Assert — the sale, its cart, and the field ready for the next scan.
        expect(find.byType(QuickAddPage), findsNothing);
        expect(find.text('Ron Cartavio 750ml'), findsOneWidget);
        expect(saleFieldHasFocus(tester), isTrue);
        await scan(tester, '7750182000123');

        // Act
        await tester.sendKeyEvent(LogicalKeyboardKey.f12);
        await tester.pumpAndSettle();

        // Assert
        expect(
          find.widgetWithText(Dialog, SalesStrings.checkoutTitle),
          findsOneWidget,
        );
      }, variant: onWindows);

      testWidgets('does not ask with an empty cart', (tester) async {
        // Arrange
        await openSale(tester);

        // Act
        await switchUser(tester);

        // Assert
        expect(currentUser.isSignedIn, isFalse);
      });
    });

    testWidgets('D38.1: a sale recorded under the closing question leaves the '
        'keyboard to the question, and "Volver" gives it back to the sale', (
      tester,
    ) async {
      // Arrange — a purchase with a line, and a sale being recorded.
      final answer = Completer<Result<RecordedSale, AppError>>();
      when(() => recordSale(any())).thenAnswer((_) => answer.future);
      final field = find.widgetWithText(TextField, SalesStrings.searchHint);
      currentUser.signIn(buildUser());
      await openPurchases(tester);
      await scanRum(tester);
      await click(tester, find.text(AppStrings.tabSale));
      await tester.enterText(field, '7751234000011');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      // With the mouse: the click must not take the focus from the field.
      await click(tester, find.text(SalesStrings.checkout));
      await tester.enterText(find.byType(TextFormField).last, '50');
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      verify(() => recordSale(any())).called(1);

      // Act — she closes the program, and then the sale answers.
      final closing = tester.binding.handleRequestAppExit();
      await tester.pumpAndSettle(const Duration(milliseconds: 50));
      expect(question, findsOneWidget);
      answer.complete(
        const Success(
          RecordedSale(
            id: 'sale-1',
            receiptNumber: 12,
            total: 3200,
            occurredAt: 1,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assert — the sale is recorded, and F1 does not reach it.
      expect(question, findsOneWidget);
      expect(saleFieldHasFocus(tester), isFalse);
      await tester.sendKeyEvent(LogicalKeyboardKey.f1);
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);

      // Act
      await click(tester, find.text(PurchasesStrings.discardBack));

      // Assert — Flutter asks every listener it had when she closed, the one
      // of the checkout's text field too, gone by now. It complains in debug
      // alone, and goes on.
      expect(await closing, AppExitResponse.cancel);
      expect(
        tester.takeException().toString(),
        contains('AppLifecycleListener was used after being disposed'),
      );
      expect(saleFieldHasFocus(tester), isTrue);
    }, variant: onWindows);

    testWidgets('BR-128: the assistant opens Licencia from the menu, and goes '
        'back to the catalog', (tester) async {
      await openPurchases(tester);

      await tap(tester, find.byType(UserMenu));
      await tap(tester, find.text(AppStrings.license));
      expect(find.text(testPcCode), findsOneWidget);
      await tap(tester, find.byType(BackButton));

      expect(find.byType(LicensePage), findsNothing);
      expect(router.routeInformationProvider.value.uri.path, '/');
    });

    testWidgets('BR-128: "Ver licencia" opens it from the sale, after asking '
        'for a product edited, and the cart stays', (tester) async {
      // Arrange — no license, a sale half built and a product edited.
      licensing.status = const LicenseStatus.none();
      currentUser.signIn(buildUser());
      await openPurchases(tester);
      router.go('/products/prod-1/edit');
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, CatalogStrings.nameLabel),
        'Otro nombre',
      );
      await tap(tester, find.text(AppStrings.tabSale));
      await tester.enterText(
        find.widgetWithText(TextField, SalesStrings.searchHint),
        '7751234000011',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      // Act
      await click(tester, find.text(SalesStrings.seeLicense));
      await click(tester, find.text(CatalogStrings.leaveProductFormBack));

      // Assert — still in the sale, and the next scan lands there.
      expect(find.byType(LicensePage), findsNothing);
      expect(saleFieldHasFocus(tester), isTrue);

      // Act
      await click(tester, find.text(SalesStrings.seeLicense));
      await click(tester, find.text(CatalogStrings.leaveProductFormConfirm));

      // Assert
      expect(find.byType(LicensePage), findsOneWidget);
      expect(saleFieldHasFocus(tester), isFalse);
      await tap(tester, find.text(AppStrings.tabSale));
      expect(find.text('Ron Cartavio 750ml'), findsOneWidget);
    }, variant: onWindows);

    testWidgets('D47: "Licencia" asks before it drops a product edited, and '
        '"Volver" keeps it', (tester) async {
      // Arrange
      currentUser.signIn(buildUser());
      await openPurchases(tester);
      router.go('/products/prod-1/edit');
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, CatalogStrings.nameLabel),
        'Otro nombre',
      );
      await tester.pumpAndSettle();
      Future<void> openLicense() async {
        await tap(tester, find.byType(UserMenu));
        await tap(tester, find.text(AppStrings.license));
      }

      // Act
      await openLicense();
      await tap(tester, find.text(CatalogStrings.leaveProductFormBack));

      // Assert
      expect(find.text('Otro nombre'), findsOneWidget);
      expect(find.byType(LicensePage), findsNothing);

      // Act
      await openLicense();
      await tap(tester, find.text(CatalogStrings.leaveProductFormConfirm));

      // Assert
      expect(find.byType(LicensePage), findsOneWidget);
    });

    testWidgets('D47.1: with a product edited too, both are asked about, and '
        '"Volver" on the second loses neither', (tester) async {
      // Arrange — a purchase with a line, then a product with a new name.
      currentUser.signIn(buildUser());
      await openPurchases(tester);
      await scanRum(tester);
      router.go('/products/prod-1/edit');
      await tester.pumpAndSettle();
      final name = find.widgetWithText(TextFormField, CatalogStrings.nameLabel);
      await tester.enterText(name, 'Otro nombre');
      await tester.pumpAndSettle();

      // Act
      await switchUser(tester);
      expect(question, findsOneWidget);
      await tap(tester, find.text(PurchasesStrings.discardConfirm));
      expect(
        find.text(CatalogStrings.leaveProductFormQuestion),
        findsOneWidget,
      );
      await tap(tester, find.text(CatalogStrings.leaveProductFormBack));

      // Assert
      expect(currentUser.isSignedIn, isTrue);
      expect(find.text('Otro nombre'), findsOneWidget);
      await tap(tester, find.text(AppStrings.tabPurchases));
      expect(find.text('Ron Cartavio 750ml'), findsOneWidget);

      // Act — and accepting both signs her out.
      await switchUser(tester);
      await tap(tester, find.text(PurchasesStrings.discardConfirm));
      await tap(tester, find.text(CatalogStrings.leaveProductFormConfirm));

      // Assert
      expect(currentUser.isSignedIn, isFalse);
    });
  });
}

/// The route paths of [matches], with the shell's own match opened up.
List<String> _paths(List<RouteMatchBase> matches) => [
  for (final match in matches)
    if (match is ShellRouteMatch)
      ..._paths(match.matches)
    else
      (match.route as GoRoute).path,
];

GoRoute _lastRoute(List<RouteMatchBase> matches) {
  final last = matches.last;
  return last is ShellRouteMatch
      ? _lastRoute(last.matches)
      : last.route as GoRoute;
}

class _MockBuildContext extends Mock implements BuildContext {}

class _MockRouterState extends Mock implements GoRouterState {}

class _MockNavigationShell extends Mock implements StatefulNavigationShell {
  @override
  String toString({DiagnosticLevel minLevel = DiagnosticLevel.info}) =>
      '_MockNavigationShell';
}

void _restrictedTests() {
  group('BR-113: a screen reserved for the administrator', () {
    const reserved = [
      '/products/new',
      '/products/p1/edit',
      '/categories',
      '/bulk-load',
      '/users',
      '/printer',
      '/store',
      '/backup',
      '/reports',
      '/purchases/suppliers',
    ];

    // The route's own builder, called directly: mounting the stack would
    // build the catalog underneath, which resolves its BLoC from `getIt`.
    Widget pageAt(CurrentUser currentUser, String location) {
      final router = buildAppRouter(currentUser, _setUp);
      final route = _lastRoute(
        router.configuration.findMatch(Uri.parse(location)).matches,
      );
      final state = _MockRouterState();
      when(() => state.uri).thenReturn(Uri.parse(location));
      when(() => state.pathParameters).thenReturn({'id': 'p1'});
      return route.builder!(_MockBuildContext(), state);
    }

    for (final location in reserved) {
      test('should tell the assistant $location needs the administrator', () {
        // Act
        final page = pageAt(signedInAssistant(), location);

        // Assert
        expect(page, isA<NeedsAdministratorScreen>());
      });

      test('should open $location for the administrator', () {
        // Act
        final page = pageAt(signedInAdmin(), location);

        // Assert
        expect(page, isNot(isA<NeedsAdministratorScreen>()));
      });
    }

    test('BR-126: the warning on the bar should open Respaldo for the '
        'administrator alone', () {
      VoidCallback? onOpenFor(CurrentUser currentUser) {
        final shell = buildAppRouter(
          currentUser,
          _setUp,
        ).configuration.routes.whereType<StatefulShellRoute>().single;
        final state = _MockRouterState();
        when(() => state.uri).thenReturn(Uri.parse('/'));
        final page = shell.builder!(
          _MockBuildContext(),
          state,
          _MockNavigationShell(),
        ) as AppShell;
        return (page.backupStatus as BackupStatusEntry).onOpen;
      }

      expect(onOpenFor(signedInAdmin()), isNotNull);
      expect(onOpenFor(signedInAssistant()), isNull);
    });

    // BR-110: the cash session is shared; the assistant opens, moves and
    // closes it too (PR #6 review).
    test('BR-110: should open the cash screen for the assistant', () {
      // Act
      final page = pageAt(signedInAssistant(), '/cash');

      // Assert
      expect(page, isA<CashPage>());
    });

    test('BR-110: should open the sales screen for the assistant', () {
      // Act
      final page = pageAt(signedInAssistant(), '/sale');

      // Assert
      expect(page, isA<SalePage>());
    });

    test('BR-128: should open Licencia for both roles', () {
      for (final currentUser in [signedInAdmin(), signedInAssistant()]) {
        expect(pageAt(currentUser, '/license'), isA<LicensePage>());
      }
    });

    // BR-114: the one catalog write the assistant makes, mid-sale.
    test('BR-114: should open quick add from a sale for the assistant, '
        'returning to the sale', () {
      // Act
      final page = pageAt(signedInAssistant(), '/sale/new-product?barcode=1');

      // Assert
      expect(
        page,
        isA<QuickAddPage>()
            .having((p) => p.returnsToSale, 'returnsToSale', isTrue)
            .having((p) => p.initialBarcode, 'initialBarcode', '1'),
      );
    });
  });
}

/// The view kept for the review of BR-114 (ADR-0038, amended 2026-12-14): the
/// catalog stays mounted under the product form, so she comes back to the chip
/// and the term she left.
///
/// The app's own router and pages; only the data and the dark bar's blocs are
/// stood in for.
void _catalogViewTests() {
  group('BR-114, ADR-0038: the view kept', () {
    late CurrentUser admin;
    late GoRouter router;
    late _CatalogInMemory catalog;

    setUp(() {
      admin = signedInAdmin();
      router = buildAppRouter(admin, StorePresence(isSetUp: true));
      catalog = _CatalogInMemory([
        for (final (id, name, barcode, pending) in [
          ('a', 'Ron nuevo', '7750000000017', true),
          ('b', 'Ron viejo', '7750000000024', true),
          ('c', 'Ron añejo', '7750000000031', true),
          ('d', 'Cerveza Pilsen', '7750000000048', false),
        ])
          buildEntry(
            product: buildProduct(id: id, name: name, pendingReview: pending),
            // Its own packaging: one belongs to one product (INV-02, INV-04).
            packagings: [
              buildPackaging(id: 'pack-$id', productId: id, barcode: barcode),
            ],
          ),
      ]);
      final repository = catalog.repository;

      final backup = _MockBackupBloc();
      when(() => backup.state).thenReturn(const BackupState.loading());
      final prints = _MockPrintQueueBloc();
      when(() => prints.state).thenReturn(const PrintQueueState.loading());
      final cash = MockCashSessionBloc();
      when(() => cash.state).thenReturn(const CashSessionState.loading());

      getIt
        ..registerFactory(
          () => CatalogBloc(
            repository,
            SetProductActiveUseCase(repository, admin),
            RecordStocktakeUseCase(repository, admin),
            RecordStockExitUseCase(repository, admin, FakeLicensing()),
          ),
        )
        ..registerFactory(
          () => ProductFormBloc(
            repository,
            SaveProductUseCase(repository, admin),
          ),
        )
        ..registerFactory<BackupBloc>(() => backup)
        ..registerFactory<PrintQueueBloc>(() => prints)
        ..registerFactory<CashSessionBloc>(() => cash);
    });

    tearDown(() async {
      await getIt.unregister<CatalogBloc>();
      await getIt.unregister<ProductFormBloc>();
      await getIt.unregister<BackupBloc>();
      await getIt.unregister<PrintQueueBloc>();
      await getIt.unregister<CashSessionBloc>();
      router.dispose();
      await catalog.close();
    });

    Finder inTable(Finder finder) =>
        find.descendant(of: find.byType(CatalogTable), matching: finder);

    Finder inPane(Finder finder) =>
        find.descendant(of: find.byType(CatalogDetailPane), matching: finder);

    Future<void> tap(WidgetTester tester, Finder finder) async {
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> pumpCatalog(WidgetTester tester) async {
      // The pane's three buttons, measured in the app's own font (ADR-0038).
      await loadAppFont(tester);
      tester.view
        ..physicalSize = storeScreen
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
      );
      await tester.pumpAndSettle();
    }

    /// The "Por revisar" chip and a term, then the form of the second row.
    Future<void> openSecondPending(WidgetTester tester) async {
      await pumpCatalog(tester);
      await tap(tester, find.text('Por revisar · 3'));
      await tester.enterText(find.byType(TextField), 'ron');
      await tester.pumpAndSettle();
      await tap(tester, inTable(find.text('Ron viejo')));
      await tap(tester, inPane(find.text(CatalogStrings.editProduct)));
      expect(find.byType(ProductFormPage), findsOneWidget);
    }

    void expectView(WidgetTester tester, {required String chip}) {
      expect(find.byType(ProductFormPage), findsNothing);
      expect(
        tester
            .widget<FilterPill>(find.widgetWithText(FilterPill, chip))
            .isSelected,
        isTrue,
      );
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'ron',
      );
      expect(inTable(find.text('Cerveza Pilsen')), findsNothing);
    }

    String? selectedRow(WidgetTester tester) => tester
        .widget<CatalogTable>(find.byType(CatalogTable))
        .selectedProductId;

    testWidgets(
      'ADR-0038: after saving, the chip and the term stay and the first '
      'product left is selected',
      (tester) async {
        // Arrange
        await openSecondPending(tester);

        // Act
        await tap(tester, find.text(CatalogStrings.saveProduct));

        // Assert
        expectView(tester, chip: 'Por revisar · 2');
        expect(inTable(find.text('Ron viejo')), findsNothing);
        expect(selectedRow(tester), 'a');
        expect(inPane(find.text('Ron nuevo')), findsOneWidget);

        // Act — the other two, one after the other.
        for (var i = 0; i < 2; i++) {
          // "Producto guardado." covers the pane's buttons until it leaves.
          await tester.pump(const Duration(seconds: 5));
          await tester.pumpAndSettle();
          await tap(tester, inPane(find.text(CatalogStrings.editProduct)));
          await tap(tester, find.text(CatalogStrings.saveProduct));
        }

        // Assert — nothing left, and the view is still hers.
        expectView(tester, chip: 'Por revisar · 0');
        expect(find.text(CatalogStrings.noProductSelected), findsOneWidget);
      },
    );

    testWidgets('ADR-0038: going back should leave the view as it was', (
      tester,
    ) async {
      // Arrange
      await openSecondPending(tester);

      // Act
      await tap(tester, find.byType(BackButton));

      // Assert
      expectView(tester, chip: 'Por revisar · 3');
      expect(selectedRow(tester), 'b');
      expect(inPane(find.text('Ron viejo')), findsOneWidget);
    });

    testWidgets(
      'ADR-0038: a saved product still in the view should stay selected',
      (tester) async {
        // Arrange — "Todas", where saving removes nothing.
        await pumpCatalog(tester);
        await tap(tester, inTable(find.text('Ron viejo')));
        await tap(tester, inPane(find.text(CatalogStrings.editProduct)));

        // Act
        await tap(tester, find.text(CatalogStrings.saveProduct));

        // Assert
        expect(selectedRow(tester), 'b');
        expect(inPane(find.text('Ron viejo')), findsOneWidget);
      },
    );

    group('D47: the dark bar asks before it drops a product being edited', () {
      final question = find.text(CatalogStrings.leaveProductFormQuestion);
      final name = find.widgetWithText(TextFormField, CatalogStrings.nameLabel);

      Future<void> editName(WidgetTester tester) async {
        await openSecondPending(tester);
        await tester.enterText(name, 'Ron corregido');
        await tester.pumpAndSettle();
      }

      Future<void> openMenu(WidgetTester tester, String entry) async {
        await tap(tester, find.byType(UserMenu));
        await tap(tester, find.text(entry));
      }

      testWidgets('tapping the open Catálogo tab: "Volver" stays, "Salir sin '
          'guardar" goes to the list', (tester) async {
        // Arrange
        await editName(tester);

        // Act
        await tap(tester, find.text(AppStrings.tabCatalog));
        expect(question, findsOneWidget);
        await tap(tester, find.text(CatalogStrings.leaveProductFormBack));

        // Assert
        expect(find.text('Ron corregido'), findsOneWidget);

        // Act
        await tap(tester, find.text(AppStrings.tabCatalog));
        await tap(tester, find.text(CatalogStrings.leaveProductFormConfirm));

        // Assert
        expectView(tester, chip: 'Por revisar · 3');
        expect(inTable(find.text('Ron viejo')), findsOneWidget);
      });

      for (final entry in [
        AppStrings.manageUsers,
        AppStrings.printerSettings,
        AppStrings.storeData,
        AppStrings.backup,
      ]) {
        testWidgets('"$entry" in the user menu, from another tab too', (
          tester,
        ) async {
          // Arrange
          await editName(tester);
          await tap(tester, find.text(AppStrings.tabCash));

          // Act
          await openMenu(tester, entry);

          // Assert
          expect(question, findsOneWidget);
          await tap(tester, find.text(CatalogStrings.leaveProductFormBack));
          await tap(tester, find.text(AppStrings.tabCatalog));
          expect(find.text('Ron corregido'), findsOneWidget);
        });
      }

      testWidgets("the copies' warning", (tester) async {
        // Arrange
        await editName(tester);

        // Act
        tester
            .widget<BackupStatusEntry>(find.byType(BackupStatusEntry))
            .onOpen!();
        await tester.pumpAndSettle();

        // Assert
        expect(question, findsOneWidget);
        await tap(tester, find.text(CatalogStrings.leaveProductFormBack));
        expect(find.text('Ron corregido'), findsOneWidget);
      });

      testWidgets('"Cambiar usuario": "Volver" keeps her signed in', (
        tester,
      ) async {
        // Arrange
        await editName(tester);

        // Act
        await openMenu(tester, AppStrings.switchUser);

        // Assert
        expect(question, findsOneWidget);
        await tap(tester, find.text(CatalogStrings.leaveProductFormBack));
        expect(admin.isSignedIn, isTrue);
        expect(find.text('Ron corregido'), findsOneWidget);
      });

      testWidgets('another tab keeps it, so it does not ask', (tester) async {
        // Arrange
        await editName(tester);

        // Act
        await tap(tester, find.text(AppStrings.tabCash));
        expect(question, findsNothing);
        await tap(tester, find.text(AppStrings.tabCatalog));

        // Assert
        expect(question, findsNothing);
        expect(find.text('Ron corregido'), findsOneWidget);
      });

      testWidgets('with nothing changed, nothing asks', (tester) async {
        // Arrange
        await openSecondPending(tester);

        // Act
        await tap(tester, find.text(AppStrings.tabCatalog));

        // Assert
        expect(question, findsNothing);
        expectView(tester, chip: 'Por revisar · 3');
      });
    });
  });
}

/// A repository whose stream replays the catalog and follows its saves, as the
/// real one does.
class _CatalogInMemory {
  _CatalogInMemory(this._entries) {
    registerFallbackValue(buildProduct());
    when(repository.watchCatalog).thenAnswer(
      (_) => Stream.multi((listener) {
        listener.add(_entries);
        final subscription = _changes.stream.listen(listener.add);
        listener.onCancel = subscription.cancel;
      }),
    );
    when(repository.watchCategories)
        .thenAnswer((_) => Stream.value([buildCategory()]));
    when(() => repository.findReturnableLinks(any()))
        .thenAnswer((_) async => const Success({}));
    when(() => repository.findPackagingsLinkingTo(any()))
        .thenAnswer((_) async => const Success([]));
    when(
      () => repository.saveProduct(
        product: any(named: 'product'),
        isNew: any(named: 'isNew'),
        packagings: any(named: 'packagings'),
        returnableLinksByPackagingId: any(
          named: 'returnableLinksByPackagingId',
        ),
      ),
    ).thenAnswer((invocation) async {
      final product = invocation.namedArguments[#product] as Product;
      final saved = buildEntry(product: product);
      _entries = [
        for (final entry in _entries)
          if (entry.product.id == product.id) saved else entry,
      ];
      _changes.add(_entries);
      return Success(saved);
    });
  }

  final repository = _MockCatalogRepository();
  final _changes = StreamController<List<ProductWithPackagings>>.broadcast();
  List<ProductWithPackagings> _entries;

  Future<void> close() => _changes.close();
}

class _MockCatalogRepository extends Mock implements CatalogRepository {}

class _MockBackupBloc extends MockBloc<BackupEvent, BackupState>
    implements BackupBloc {}

class _MockPrintQueueBloc extends MockBloc<PrintQueueEvent, PrintQueueState>
    implements PrintQueueBloc {}
