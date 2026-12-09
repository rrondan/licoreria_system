import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/design_system/theme/app_theme.dart';

/// The store PC's screen (ADR-0038). Widgets are mounted at this size so an
/// overflow there fails the test that mounts them.
const Size storeScreen = Size(1366, 768);

/// Mounts [child] in the app's theme, on a 1366×768 view.
Future<void> pumpHosted(
  WidgetTester tester,
  Widget child, {
  Size size = storeScreen,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(body: child),
    ),
  );
  await tester.pump();
}
