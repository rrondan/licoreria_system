import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_theme.dart';
import 'package:licoreria_system/core/navigation/needs_administrator_screen.dart';

import '../../support/widget_host.dart';

/// BR-113: a restricted screen reached anyway says it needs the administrator,
/// rather than showing the data.
void main() {
  const startScreen = Key('start-screen');

  Future<void> pumpScreen(WidgetTester tester) async {
    tester.view
      ..physicalSize = storeScreen
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: '/restricted',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const SizedBox(key: startScreen),
        ),
        GoRoute(
          path: '/restricted',
          builder: (_, _) => const NeedsAdministratorScreen(),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('should say the screen needs the administrator', (tester) async {
    await pumpScreen(tester);

    expect(find.text(AppStrings.needsAdministrator), findsOneWidget);
  });

  testWidgets('should take her back to the start', (tester) async {
    // Arrange
    await pumpScreen(tester);

    // Act
    await tester.tap(find.text(AppStrings.backToStart));
    await tester.pumpAndSettle();

    // Assert
    expect(find.byKey(startScreen), findsOneWidget);
  });
}
