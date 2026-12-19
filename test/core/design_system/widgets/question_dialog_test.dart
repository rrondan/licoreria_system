import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/design_system/widgets/question_dialog.dart';

import '../../../support/widget_host.dart';

/// The question asked before something is lost: only confirming loses it.
void main() {
  /// Wrapped, so that awaiting this does not await her answer.
  Future<({Future<bool> answer})> ask(WidgetTester tester) async {
    await pumpHosted(tester, const SizedBox());
    final answer = showQuestionDialog(
      tester.element(find.byType(SizedBox).first),
      question: 'question',
      back: 'back',
      confirm: 'confirm',
    );
    await tester.pumpAndSettle();
    expect(find.text('question'), findsOneWidget);
    return (answer: answer);
  }

  final ways = <String, (Future<void> Function(WidgetTester), bool)>{
    'confirming': ((tester) => tester.tap(find.text('confirm')), true),
    'going back': ((tester) => tester.tap(find.text('back')), false),
    'Esc': ((tester) => tester.sendKeyEvent(LogicalKeyboardKey.escape), false),
    'a click outside': ((tester) => tester.tapAt(Offset.zero), false),
  };

  for (final MapEntry(key: way, value: (act, expected)) in ways.entries) {
    testWidgets('$way should answer $expected', (tester) async {
      // Arrange
      final (:answer) = await ask(tester);

      // Act
      await act(tester);
      await tester.pumpAndSettle();

      // Assert
      expect(await answer, expected);
      expect(find.text('question'), findsNothing);
    });
  }
}
