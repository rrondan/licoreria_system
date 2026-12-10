import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/users/presentation/widgets/atoms.dart';

import '../../../../../support/widget_host.dart';

/// BR-116: the code is typed from paper, so the field groups it the way the
/// paper does while she types.
void main() {
  group('RecoveryCodeInputFormatter', () {
    final formatter = RecoveryCodeInputFormatter();

    TextEditingValue typed(String text, {int? cursor}) => TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: cursor ?? text.length),
    );

    TextEditingValue edit(String before, String after, {int? cursor}) =>
        formatter.formatEditUpdate(typed(before), typed(after, cursor: cursor));

    test('should add the dash once the next group starts, not before', () {
      expect(edit('REC', 'RECU').text, 'RECU');
      expect(edit('RECU', 'RECUP').text, 'RECU-P');
      expect(edit('RECU-PER', 'RECU-PERA').text, 'RECU-PERA');
      expect(edit('RECU-PERA', 'RECU-PERA2').text, 'RECU-PERA-2');
    });

    test('should keep the cursor after what she typed, past the new dash', () {
      // Act
      final result = edit('RECU', 'RECUP');

      // Assert
      expect(result.selection.baseOffset, 'RECU-P'.length);
    });

    test('should upper-case, and drop spaces and anything not a letter or '
        'digit', () {
      expect(edit('', 'recu pera_2345').text, 'RECU-PERA-2345');
    });

    test('should accept the dashes when she types them too', () {
      expect(edit('', 'RECU-PERA-2345').text, 'RECU-PERA-2345');
      expect(edit('RECU', 'RECU-').text, 'RECU');
    });

    test('should stop at twelve characters', () {
      expect(edit('RECU-PERA-2345', 'RECU-PERA-23456').text, 'RECU-PERA-2345');
    });

    test('should group a pasted code', () {
      expect(edit('', 'RECUPERA2345').text, 'RECU-PERA-2345');
    });

    test('Backspace over a dash should delete the character before it', () {
      // Arrange — the cursor sits right after the dash: "RECU-|P".
      // Backspace removes the dash and leaves "RECU|P".

      // Act
      final result = edit('RECU-P', 'RECUP', cursor: 4);

      // Assert
      expect(result.text, 'RECP');
      expect(result.selection.baseOffset, 3);
    });

    test('Backspace at the end should simply shorten the code', () {
      // Act
      final result = edit('RECU-P', 'RECU-');

      // Assert
      expect(result.text, 'RECU');
      expect(result.selection.baseOffset, 4);
    });

    test('Delete over a dash should delete the character after it, and '
        'leave the cursor where it was (PR #5 review S1)', () {
      // Arrange — the cursor sits right before the dash: "RECU|-PERA".
      // Delete removes the dash and leaves "RECU|PERA", cursor unmoved.

      // Act
      final result = formatter.formatEditUpdate(
        typed('RECU-PERA', cursor: 4),
        typed('RECUPERA', cursor: 4),
      );

      // Assert — the P went, not the U before the cursor.
      expect(result.text, 'RECU-ERA');
      expect(result.selection.baseOffset, 4);
    });
  });

  testWidgets('should show the dashes while she types the code', (
    tester,
  ) async {
    // Arrange
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await pumpHosted(
      tester,
      RecoveryCodeField(
        controller: controller,
        label: 'Código',
        hint: 'XXXX-XXXX-XXXX',
      ),
    );

    // Act
    await tester.enterText(find.byType(TextField), 'recupera2345');
    await tester.pump();

    // Assert
    expect(controller.text, 'RECU-PERA-2345');
    expect(find.text('RECU-PERA-2345'), findsOneWidget);
  });

  testWidgets('should add each dash as she types, one character at a time', (
    tester,
  ) async {
    // Arrange
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await pumpHosted(
      tester,
      RecoveryCodeField(
        controller: controller,
        label: 'Código',
        hint: 'XXXX-XXXX-XXXX',
      ),
    );
    final seen = <String>[];

    // Act — each keystroke reaches the field as the whole text plus one
    // character, the way the platform's text input sends it.
    for (final character in 'recupera2'.split('')) {
      await tester.enterText(
        find.byType(TextField),
        controller.text + character,
      );
      await tester.pump();
      seen.add(controller.text);
    }

    // Assert
    expect(seen, [
      'R',
      'RE',
      'REC',
      'RECU',
      'RECU-P',
      'RECU-PE',
      'RECU-PER',
      'RECU-PERA',
      'RECU-PERA-2',
    ]);
  });
}
