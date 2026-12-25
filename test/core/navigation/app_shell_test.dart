import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:licoreria_system/core/cash/selling_status.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_theme.dart';
import 'package:licoreria_system/core/design_system/widgets/bar_alert_chip.dart';
import 'package:licoreria_system/core/design_system/widgets/tocapu_stripe.dart';
import 'package:licoreria_system/core/di/injection.dart';
import 'package:licoreria_system/core/navigation/app_shell.dart';
import 'package:licoreria_system/core/navigation/leave_questions.dart';
import 'package:licoreria_system/core/navigation/user_menu.dart';
import 'package:licoreria_system/features/backup/constants/backup_strings.dart';
import 'package:licoreria_system/features/sales/presentation/bloc/sale_bloc.dart';
import 'package:licoreria_system/features/sales/presentation/pages/sale_page.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/license_mocks.dart';
import '../../support/sales_fixtures.dart';
import '../../support/sales_mocks.dart';
import '../../support/user_fixtures.dart';
import '../../support/widget_host.dart';

/// The persistent shell — ADR-0013, 2026-12-10.
void main() {
  const cashStatus = Text('cash-status');
  const userMenu = Text('user-menu');

  group('ShellBar', () {
    Future<List<int>> pumpBar(WidgetTester tester, {int current = 0}) async {
      final selected = <int>[];
      await pumpHosted(
        tester,
        Column(
          children: [
            ShellBar(
              currentIndex: current,
              onTabSelected: selected.add,
              cashStatus: cashStatus,
              userMenu: userMenu,
            ),
          ],
        ),
      );
      return selected;
    }

    testWidgets('should show the brand, the six tabs, the cash session and '
        'the user, 56 px tall on n900', (tester) async {
      await pumpBar(tester);

      expect(find.text(AppStrings.brand), findsOneWidget);
      for (final tab in ShellBar.tabs) {
        expect(find.text(tab), findsOneWidget);
      }
      expect(find.text('cash-status'), findsOneWidget);
      expect(find.text('user-menu'), findsOneWidget);
      expect(
        tester.getSize(find.byType(ShellBar)).height,
        AppSpacing.tabBarHeight,
      );
      final material = tester.widget<Material>(
        find.descendant(
          of: find.byType(ShellBar),
          matching: find.byType(Material),
        ),
      );
      expect(material.color, AppColors.n900);
    });

    test('BR-115: Compras is the sixth tab, after Clientes, for both '
        'roles', () {
      expect(ShellBar.tabs, [
        AppStrings.tabSale,
        AppStrings.tabCatalog,
        AppStrings.tabCash,
        AppStrings.tabSales,
        AppStrings.tabCustomers,
        AppStrings.tabPurchases,
      ]);
      expect(AppStrings.tabPurchases, 'Compras');
    });

    test('D47: the tab the user menu opens its screens in is Catálogo', () {
      expect(ShellBar.tabs[AppShell.catalogTab], AppStrings.tabCatalog);
    });

    testWidgets('the open tab is n0 and bold; the others n100', (tester) async {
      await pumpBar(tester, current: 1);

      final open = tester.widget<Text>(find.text(AppStrings.tabCatalog));
      final other = tester.widget<Text>(find.text(AppStrings.tabSale));
      expect(open.style!.color, AppColors.n0);
      expect(open.style!.fontWeight, FontWeight.w700);
      expect(other.style!.color, AppColors.textOnDark);
      expect(other.style!.fontWeight, FontWeight.w500);
    });

    testWidgets('should fit every warning at once on the store PC', (
      tester,
    ) async {
      // Arrange — the app's own font: the test font is much wider.
      for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
        final bytes = await tester.runAsync(
          File('assets/fonts/archivo/Archivo-$weight.ttf').readAsBytes,
        );
        await (FontLoader(
          'Archivo',
        )..addFont(Future.value(ByteData.sublistView(bytes!)))).load();
      }
      Widget chip(String label) => Padding(
        padding: const EdgeInsets.only(right: AppSpacing.lg),
        child: BarAlertChip(child: Text(label)),
      );

      // Act — the longest text of each.
      await pumpHosted(
        tester,
        Column(
          children: [
            ShellBar(
              currentIndex: 0,
              onTabSelected: (_) {},
              backupStatus: chip(BackupStrings.barFailed),
              printStatus: chip('99 tickets sin imprimir · Reintentar'),
              cashStatus: const BarAlertChip(child: Text('Caja del 30 sept.')),
              userMenu: UserMenu(
                currentUser: signedInAdmin(),
                leaveQuestions: LeaveQuestions(),
              ),
            ),
          ],
        ),
      );

      // Assert — with no overflow, which would have thrown.
      expect(
        tester.getRect(find.byType(UserMenu)).right,
        storeScreen.width - AppSpacing.lg,
      );
    });

    testWidgets('a tap selects that tab', (tester) async {
      final selected = await pumpBar(tester);

      await tester.tap(find.text(AppStrings.tabCash));

      expect(selected, [2]);
    });
  });

  group('AppShell', () {
    late MockSalesRepository repository;

    setUp(() {
      repository = MockSalesRepository();
      when(
        repository.watchSellablePackagings,
      ).thenAnswer((_) => Stream.value([pilsenBottle(), pilsenCrate(), rum()]));
      when(repository.watchSellingStatus)
          .thenAnswer((_) => Stream.value(const SellingStatus.open()));
      // A new BLoC each time: if the tab were rebuilt, the cart would be lost.
      getIt.registerFactory<SaleBloc>(
        () => SaleBloc(repository, MockRecordSaleUseCase(), FakeLicensing()),
      );
    });

    tearDown(() => getIt.unregister<SaleBloc>());

    Future<void> pumpShell(WidgetTester tester) async {
      tester.view
        ..physicalSize = storeScreen
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final router = GoRouter(
        initialLocation: '/sale',
        routes: [
          StatefulShellRoute.indexedStack(
            builder: (context, state, navigationShell) => AppShell(
              navigationShell: navigationShell,
              leaveQuestions: LeaveQuestions(),
              backupStatus: const SizedBox.shrink(),
              printStatus: const SizedBox.shrink(),
              cashStatus: cashStatus,
              userMenu: userMenu,
            ),
            branches: [
              StatefulShellBranch(
                routes: [
                  GoRoute(path: '/sale', builder: (_, _) => const SalePage()),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(path: '/', builder: (_, _) => const Text('catalog')),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/cash',
                    builder: (_, _) => const Material(
                      child: TextField(key: Key('cash-field')),
                    ),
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
      await tester.pumpAndSettle();
    }

    testWidgets('should draw the tocapu stripe under the bar', (tester) async {
      await pumpShell(tester);

      final bar = tester.getRect(find.byType(ShellBar));
      final stripe = tester.getRect(find.byType(TocapuStripe));
      expect(stripe.top, bar.bottom);
    });

    testWidgets('a cart half built survives a trip to Catálogo and back', (
      tester,
    ) async {
      // Arrange
      await pumpShell(tester);
      await tester.enterText(find.byType(TextField), '7751234000011');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('Ron Cartavio 750ml'), findsOneWidget);

      // Act
      await tester.tap(find.text(AppStrings.tabCatalog));
      await tester.pumpAndSettle();
      expect(find.text('catalog'), findsOneWidget);
      await tester.tap(find.text(AppStrings.tabSale));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Ron Cartavio 750ml'), findsOneWidget);
    });

    // The scanner types into whatever has the focus.
    for (final usesOtherField in [false, true]) {
      testWidgets('coming back to Venta puts the focus in its field, so a scan '
          'lands there (other field used: $usesOtherField)', (tester) async {
        // Arrange
        await pumpShell(tester);
        await tester.tap(find.text(AppStrings.tabCash));
        await tester.pumpAndSettle();
        if (usesOtherField) {
          await tester.tap(find.byKey(const Key('cash-field')));
          await tester.pumpAndSettle();
        }

        // Act
        await tester.tap(find.text(AppStrings.tabSale));
        await tester.pumpAndSettle();

        // Assert
        final field = tester.widget<EditableText>(find.byType(EditableText));
        expect(field.focusNode.hasPrimaryFocus, isTrue);
      });
    }
  });
}
