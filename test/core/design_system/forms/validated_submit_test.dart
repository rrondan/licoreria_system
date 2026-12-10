import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/design_system/forms/validated_submit.dart';

import '../../../support/widget_host.dart';

void main() {
  const firstError = 'Falta el primero';
  const secondError = 'Falta el segundo';

  String? required(String? text, String message) =>
      (text ?? '').trim().isEmpty ? message : null;

  /// Two required fields and a Save button that records what it returned.
  Future<List<bool> Function()> pumpForm(WidgetTester tester) async {
    final key = GlobalKey<FormState>();
    final results = <bool>[];
    await pumpHosted(
      tester,
      Form(
        key: key,
        autovalidateMode: AutovalidateMode.onUserInteractionIfError,
        child: Column(
          children: [
            TextFormField(
              key: const ValueKey('first'),
              validator: (text) => required(text, firstError),
            ),
            TextFormField(
              key: const ValueKey('second'),
              validator: (text) => required(text, secondError),
            ),
            FilledButton(
              onPressed: () =>
                  results.add(key.currentState!.validateAndFocusFirstError()),
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
    return () => results;
  }

  EditableText editable(WidgetTester tester, String key) =>
      tester.widget<EditableText>(
        find.descendant(
          of: find.byKey(ValueKey(key)),
          matching: find.byType(EditableText),
        ),
      );

  testWidgets('should show no error before Save is pressed', (tester) async {
    // Arrange
    await pumpForm(tester);

    // Act — typing and erasing is not a press of Save.
    await tester.enterText(find.byKey(const ValueKey('first')), 'a');
    await tester.enterText(find.byKey(const ValueKey('first')), '');
    await tester.pump();

    // Assert
    expect(find.text(firstError), findsNothing);
  });

  testWidgets('should show every error at once and return false', (
    tester,
  ) async {
    // Arrange
    final results = await pumpForm(tester);

    // Act
    await tester.tap(find.text('Guardar'));
    await tester.pump();

    // Assert
    expect(find.text(firstError), findsOneWidget);
    expect(find.text(secondError), findsOneWidget);
    expect(results(), [false]);
  });

  testWidgets('should move the keyboard to the first field in error', (
    tester,
  ) async {
    // Arrange — the first field is fine, the focus is on the button.
    await pumpForm(tester);
    await tester.enterText(find.byKey(const ValueKey('first')), 'ok');

    // Act
    await tester.tap(find.text('Guardar'));
    await tester.pump();

    // Assert
    expect(editable(tester, 'second').focusNode.hasFocus, isTrue);
    expect(editable(tester, 'first').focusNode.hasFocus, isFalse);
  });

  testWidgets('should take an error away as soon as the field is fixed', (
    tester,
  ) async {
    // Arrange
    await pumpForm(tester);
    await tester.tap(find.text('Guardar'));
    await tester.pump();

    // Act — no second press of Save.
    await tester.enterText(find.byKey(const ValueKey('first')), 'ok');
    await tester.pump();

    // Assert
    expect(find.text(firstError), findsNothing);
    expect(find.text(secondError), findsOneWidget);
  });

  testWidgets('should return true when every field is valid', (tester) async {
    // Arrange
    final results = await pumpForm(tester);
    await tester.enterText(find.byKey(const ValueKey('first')), 'a');
    await tester.enterText(find.byKey(const ValueKey('second')), 'b');

    // Act
    await tester.tap(find.text('Guardar'));
    await tester.pump();

    // Assert
    expect(results(), [true]);
    expect(find.text(firstError), findsNothing);
  });

  testWidgets('PR #8 review S7: should focus the first button of a field with '
      'no text input', (tester) async {
    // Arrange — a choice made with buttons, like quick add's categories.
    final key = GlobalKey<FormState>();
    final firstChoice = FocusNode();
    addTearDown(firstChoice.dispose);
    await pumpHosted(
      tester,
      Form(
        key: key,
        child: Column(
          children: [
            FormField<String>(
              validator: (_) => firstError,
              builder: (_) => Row(
                children: [
                  OutlinedButton(
                    focusNode: firstChoice,
                    onPressed: () {},
                    child: const Text('Uno'),
                  ),
                  OutlinedButton(onPressed: () {}, child: const Text('Dos')),
                ],
              ),
            ),
            FilledButton(
              onPressed: () => key.currentState!.validateAndFocusFirstError(),
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );

    // Act
    await tester.tap(find.text('Guardar'));
    await tester.pump();

    // Assert
    expect(firstChoice.hasFocus, isTrue);
  });
}
