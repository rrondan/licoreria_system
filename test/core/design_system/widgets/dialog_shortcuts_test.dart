import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/design_system/widgets/dialog_shortcuts.dart';

import '../../../support/widget_host.dart';

void main() {
  testWidgets('the keys answer from the field, and after a click on an empty '
      'part takes the focus out of it', (tester) async {
    // Arrange
    var pressed = 0;
    await pumpHosted(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => showDialog<void>(
            context: context,
            builder: (_) => DialogShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.enter): () =>
                    pressed++,
              },
              child: const AlertDialog(
                title: Text('title'),
                content: TextField(autofocus: true),
              ),
            ),
          ),
          child: const Text('open'),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    bool isTyping() => tester
        .widget<EditableText>(find.byType(EditableText))
        .focusNode
        .hasFocus;

    // Act / Assert: the field keeps taking the focus on open.
    expect(isTyping(), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(pressed, 1);

    // Act / Assert
    await tester.tap(find.text('title'), kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(isTyping(), isFalse);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(pressed, 2);

    // Act / Assert: Esc still closes it.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });
}
