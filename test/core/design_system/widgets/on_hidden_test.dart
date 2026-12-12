import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/design_system/widgets/on_hidden.dart';

import '../../../support/widget_host.dart';

void main() {
  testWidgets('answers each time the tab is left, and not on coming '
      'back', (tester) async {
    // Arrange
    var hidden = 0;
    await pumpHosted(
      tester,
      OnHidden(onHidden: () => hidden++, child: const Text('tab')),
    );
    expect(hidden, 0);

    // Act / Assert
    await setTabShown(tester, shown: false);
    expect(hidden, 1);
    await setTabShown(tester, shown: true);
    expect(hidden, 1);
    await setTabShown(tester, shown: false);
    expect(hidden, 2);
  });
}
