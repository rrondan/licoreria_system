import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/design_system/widgets/reveal.dart';

import '../../../support/widget_host.dart';

void main() {
  testWidgets('scrolls only as far as it has to, down and up', (tester) async {
    // Arrange — ten rows of 100 in a list that shows three.
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    final keys = [for (var i = 0; i < 10; i++) GlobalKey()];
    await pumpHosted(
      tester,
      Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          height: 300,
          child: SingleChildScrollView(
            controller: scroll,
            child: Column(
              children: [
                for (final key in keys)
                  SizedBox(key: key, width: 100, height: 100),
              ],
            ),
          ),
        ),
      ),
    );
    Future<double> offsetAfter(int row) async {
      revealAfterFrame(keys[row]);
      tester.binding.scheduleFrame();
      await tester.pumpAndSettle();
      return scroll.offset;
    }

    // Act / Assert
    expect(await offsetAfter(1), 0, reason: 'already in sight');
    expect(await offsetAfter(4), 200, reason: 'down, to the bottom edge');
    expect(await offsetAfter(3), 200, reason: 'already in sight');
    expect(await offsetAfter(1), 100, reason: 'up, to the top edge');
  });
}
