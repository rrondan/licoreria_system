import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/cash/presentation/widgets/molecules/cash_total_row.dart';

import '../../../../../support/widget_host.dart';

void main() {
  testWidgets('should show the label and the amount in soles', (tester) async {
    // Act
    await pumpHosted(
      tester,
      const CashTotalRow(label: 'Monto inicial', amount: 5000),
    );

    // Assert
    expect(find.text('Monto inicial'), findsOneWidget);
    expect(find.text('S/ 50.00'), findsOneWidget);
  });

  testWidgets('should set the total apart', (tester) async {
    // Act
    await pumpHosted(
      tester,
      const Column(
        children: [
          CashTotalRow(label: 'a', amount: 100),
          CashTotalRow(label: 'b', amount: 100, isStrong: true),
        ],
      ),
    );

    // Assert
    final plain = tester.widget<Text>(find.text('a'));
    final strong = tester.widget<Text>(find.text('b'));
    expect(strong.style?.fontWeight, isNot(plain.style?.fontWeight));
  });
}
