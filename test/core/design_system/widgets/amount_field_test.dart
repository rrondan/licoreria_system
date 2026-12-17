import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/design_system/widgets/amount_field.dart';

import '../../../support/widget_host.dart';

void main() {
  testWidgets('should keep digits and the decimal separators only', (
    tester,
  ) async {
    // Arrange
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await pumpHosted(
      tester,
      AmountField(controller: controller, label: 'Monto (S/)'),
    );

    // Act
    await tester.enterText(find.byType(TextField), 'S/ 12,50a');

    // Assert
    expect(controller.text, '12,50');
    expect(find.text('Monto (S/)'), findsOneWidget);
  });

  testWidgets('should take the keyboard when its focus node is asked to', (
    tester,
  ) async {
    // Arrange
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    await pumpHosted(
      tester,
      AmountField(
        controller: controller,
        label: 'Monto (S/)',
        focusNode: focusNode,
      ),
    );

    // Act
    focusNode.requestFocus();
    await tester.pump();
    tester.testTextInput.enterText('12.50');
    await tester.pump();

    // Assert
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).focusNode,
      focusNode,
    );
    expect(focusNode.hasFocus, isTrue);
    expect(controller.text, '12.50');
  });
}
