import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/widgets/bar_alert_chip.dart';

import '../../../support/widget_host.dart';

/// The dark bar's warning — ADR-0037.
void main() {
  testWidgets('should set its text in n900 on corn, never corn as text', (
    tester,
  ) async {
    // Act
    await pumpHosted(
      tester,
      const Center(child: BarAlertChip(child: Text('Sin caja abierta'))),
    );

    // Assert
    final style = DefaultTextStyle.of(
      tester.element(find.text('Sin caja abierta')),
    ).style;
    expect(style.color, AppColors.n900);
    final box = tester.widget<Container>(find.byType(Container).first);
    expect((box.decoration! as BoxDecoration).color, AppColors.corn);
  });
}
