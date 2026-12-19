import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/navigation/is_covered.dart';

/// A page of a tab is the top route of its own navigator even under a dialog,
/// which opens over the whole shell (ADR-0013).
void main() {
  testWidgets('a page in a navigator of its own should be covered by a dialog '
      'of either navigator, until it closes', (tester) async {
    // Arrange
    final page = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: Navigator(
          onGenerateRoute: (_) =>
              MaterialPageRoute<void>(builder: (_) => SizedBox(key: page)),
        ),
      ),
    );
    final context = page.currentContext!;
    expect(isCovered(context), isFalse);

    for (final useRoot in [true, false]) {
      // Act
      unawaited(
        showDialog<void>(
          context: context,
          useRootNavigator: useRoot,
          builder: (_) => const Text('question'),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(isCovered(context), isTrue, reason: 'useRoot: $useRoot');

      // Act
      Navigator.of(context, rootNavigator: useRoot).pop();
      await tester.pumpAndSettle();

      // Assert
      expect(isCovered(context), isFalse, reason: 'useRoot: $useRoot');
    }
  });
}
