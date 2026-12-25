import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_theme.dart';
import 'package:licoreria_system/core/navigation/leave_questions.dart';
import 'package:licoreria_system/core/navigation/user_menu.dart';

import '../../support/user_fixtures.dart';
import '../../support/widget_host.dart';

/// The chip in the app bar: who is at the counter, and the way out — BR-111,
/// BR-113.
void main() {
  const usersScreen = Key('users-screen');
  const printerScreen = Key('printer-screen');
  const storeDataScreen = Key('store-screen');
  const backupScreen = Key('backup-screen');
  const reportsScreen = Key('reports-screen');
  const licenseScreen = Key('license-screen');

  Future<void> pumpMenu(WidgetTester tester, CurrentUser currentUser) async {
    tester.view
      ..physicalSize = storeScreen
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            appBar: AppBar(
              actions: [
                UserMenu(
                  currentUser: currentUser,
                  leaveQuestions: LeaveQuestions(),
                ),
              ],
            ),
          ),
        ),
        GoRoute(
          path: '/users',
          builder: (_, _) => const SizedBox(key: usersScreen),
        ),
        GoRoute(
          path: '/printer',
          builder: (_, _) => const SizedBox(key: printerScreen),
        ),
        GoRoute(
          path: '/store',
          builder: (_, _) => const SizedBox(key: storeDataScreen),
        ),
        GoRoute(
          path: '/backup',
          builder: (_, _) => const SizedBox(key: backupScreen),
        ),
        GoRoute(
          path: '/license',
          builder: (_, _) => const SizedBox(key: licenseScreen),
        ),
        GoRoute(
          path: '/reports',
          builder: (_, _) => const SizedBox(key: reportsScreen),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openMenu(WidgetTester tester) async {
    await tester.tap(find.byType(UserMenu));
    await tester.pumpAndSettle();
  }

  testWidgets('should show who is signed in, and her role', (tester) async {
    await pumpMenu(tester, signedInAdmin());

    expect(find.textContaining('Rosa'), findsOneWidget);
    expect(find.textContaining(AppStrings.roleAdmin), findsOneWidget);
  });

  testWidgets('should show nothing while nobody is signed in', (tester) async {
    await pumpMenu(tester, CurrentUser());

    expect(find.byType(Chip), findsNothing);
  });

  testWidgets('BR-113: should offer "Usuarios" to the administrator and take '
      'her there', (tester) async {
    // Arrange
    await pumpMenu(tester, signedInAdmin());
    await openMenu(tester);

    // Act
    await tester.tap(find.text(AppStrings.manageUsers));
    await tester.pumpAndSettle();

    // Assert
    expect(find.byKey(usersScreen), findsOneWidget);
  });

  testWidgets('BR-113: should not offer "Usuarios" to the assistant', (
    tester,
  ) async {
    // Arrange
    await pumpMenu(tester, signedInAssistant());

    // Act
    await openMenu(tester);

    // Assert
    expect(find.text(AppStrings.manageUsers), findsNothing);
    expect(find.text(AppStrings.printerSettings), findsNothing);
    expect(find.text(AppStrings.storeData), findsNothing);
    expect(find.text(AppStrings.backup), findsNothing);
    expect(find.text(AppStrings.reports), findsNothing);
    expect(find.text(AppStrings.switchUser), findsOneWidget);
  });

  testWidgets('BR-126: should offer "Respaldo" to the administrator and take '
      'her there', (tester) async {
    // Arrange
    await pumpMenu(tester, signedInAdmin());
    await openMenu(tester);

    // Act
    await tester.tap(find.text(AppStrings.backup));
    await tester.pumpAndSettle();

    // Assert
    expect(find.byKey(backupScreen), findsOneWidget);
  });

  // Either of them may load it, so the store is not stuck while the
  // administrator is away.
  for (final (role, currentUser) in [
    ('administrator', signedInAdmin()),
    ('assistant', signedInAssistant()),
  ]) {
    testWidgets('BR-128: should offer "Licencia" to the $role and take her '
        'there', (tester) async {
      await pumpMenu(tester, currentUser);
      await openMenu(tester);

      await tester.tap(find.text('Licencia'));
      await tester.pumpAndSettle();

      expect(find.byKey(licenseScreen), findsOneWidget);
    });
  }

  testWidgets('BR-128: "Licencia" should come right after "Respaldo"', (
    tester,
  ) async {
    await pumpMenu(tester, signedInAdmin());
    await openMenu(tester);

    final entries = tester
        .widgetList<ListTile>(find.byType(ListTile))
        .map((tile) => (tile.title! as Text).data)
        .toList();
    expect(
      entries.indexOf(AppStrings.license),
      entries.indexOf(AppStrings.backup) + 1,
    );
  });

  testWidgets('BR-110: should offer "Reportes" to the administrator and take '
      'her there', (tester) async {
    await pumpMenu(tester, signedInAdmin());
    await openMenu(tester);

    await tester.tap(find.text(AppStrings.reports));
    await tester.pumpAndSettle();

    expect(find.byKey(reportsScreen), findsOneWidget);
  });

  testWidgets('F10: should offer "Impresora" to the administrator and take '
      'her there', (tester) async {
    // Arrange
    await pumpMenu(tester, signedInAdmin());
    await openMenu(tester);

    // Act
    await tester.tap(find.text(AppStrings.printerSettings));
    await tester.pumpAndSettle();

    // Assert
    expect(find.byKey(printerScreen), findsOneWidget);
  });

  testWidgets('BR-121: should offer "Datos de la tienda" to the administrator '
      'and take her there', (tester) async {
    // Arrange
    await pumpMenu(tester, signedInAdmin());
    await openMenu(tester);

    // Act
    await tester.tap(find.text(AppStrings.storeData));
    await tester.pumpAndSettle();

    // Assert
    expect(find.byKey(storeDataScreen), findsOneWidget);
  });

  testWidgets('BR-111: "Cambiar usuario" should sign her out', (tester) async {
    // Arrange
    final currentUser = signedInAssistant();
    await pumpMenu(tester, currentUser);
    await openMenu(tester);

    // Act
    await tester.tap(find.text(AppStrings.switchUser));
    await tester.pumpAndSettle();

    // Assert
    expect(currentUser.isSignedIn, isFalse);
  });
}
