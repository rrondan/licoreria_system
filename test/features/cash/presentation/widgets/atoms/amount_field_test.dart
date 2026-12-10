import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/cash/presentation/widgets/atoms/amount_field.dart';

import '../../../../../support/widget_host.dart';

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
}
