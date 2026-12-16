import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
      home: Scaffold(
        body: ValueListenableBuilder(
          valueListenable: _isTabShown,
          builder: (_, shown, _) => TickerMode(enabled: shown, child: child),
        ),
      ),
    ),
  );
  await tester.pump();
}

final _isTabShown = ValueNotifier(true);

/// Leaves the hosted tab for another one, or comes back, as the shell does: it
/// stays mounted with its tickers off.
Future<void> setTabShown(WidgetTester tester, {required bool shown}) async {
  addTearDown(() => _isTabShown.value = true);
  _isTabShown.value = shown;
  await tester.pumpAndSettle();
}

/// Whether [row] is whole inside the list that scrolls it.
bool isInSight(WidgetTester tester, Finder row) {
  final list = tester.getRect(
    find.ancestor(of: row, matching: find.byType(Scrollable)).first,
  );
  final rect = tester.getRect(row);
  return rect.top >= list.top && rect.bottom <= list.bottom;
}

/// The app's own font, for a test that measures what fits (ADR-0038): the test
/// font is much wider. A loaded font stays loaded for the tests after it.
Future<void> loadAppFont(WidgetTester tester) async {
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    final bytes = await tester.runAsync(
      File('assets/fonts/archivo/Archivo-$weight.ttf').readAsBytes,
    );
    await (FontLoader(
      'Archivo',
    )..addFont(Future.value(ByteData.sublistView(bytes!)))).load();
  }
}
