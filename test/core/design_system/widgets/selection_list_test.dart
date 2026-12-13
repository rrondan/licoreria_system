import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/design_system/widgets/selection_list.dart';

import '../../../support/widget_host.dart';

void main() {
  Future<void> pumpList(
    WidgetTester tester, {
    required String? selectedId,
    Object? placedBy,
    int first = 0,
  }) => pumpHosted(
    tester,
    SelectionList(
      ids: [for (var i = first; i < 40; i++) 'row-$i'],
      selectedId: selectedId,
      placedBy: placedBy,
      itemBuilder: (index) =>
          SizedBox(height: 60, child: Text('row-${first + index}')),
    ),
  );

  ScrollPosition position(WidgetTester tester) =>
      tester.state<ScrollableState>(find.byType(Scrollable)).position;

  testWidgets('brings the one just selected into view, however far', (
    tester,
  ) async {
    // Arrange
    await pumpList(tester, selectedId: 'row-0');

    // Act / Assert
    await pumpList(tester, selectedId: 'row-35');
    await tester.pumpAndSettle();
    expect(isInSight(tester, find.text('row-35')), isTrue);
    await pumpList(tester, selectedId: 'row-2');
    await tester.pumpAndSettle();
    expect(isInSight(tester, find.text('row-2')), isTrue);
  });

  testWidgets('brings the selected one back when what places it changes', (
    tester,
  ) async {
    // Arrange — found by searching, it was the first of a short list.
    await pumpList(tester, selectedId: 'row-35', placedBy: '35', first: 35);

    // Act — the search is cleared.
    await pumpList(tester, selectedId: 'row-35', placedBy: '');
    await tester.pumpAndSettle();

    // Assert
    expect(isInSight(tester, find.text('row-35')), isTrue);
  });

  testWidgets('stays where the wheel left it while the selected one is the '
      'same', (tester) async {
    // Arrange
    await pumpList(tester, selectedId: 'row-3', first: 1);
    position(tester).jumpTo(900);
    await tester.pumpAndSettle();

    // Act — a new row on top.
    await pumpList(tester, selectedId: 'row-3');
    await tester.pumpAndSettle();

    // Assert
    expect(position(tester).pixels, 900);
  });

  testWidgets('with none selected it stays at the top', (tester) async {
    await pumpList(tester, selectedId: 'row-35');
    await pumpList(tester, selectedId: null);
    await tester.pumpAndSettle();
    expect(position(tester).pixels, 0);
  });
}
