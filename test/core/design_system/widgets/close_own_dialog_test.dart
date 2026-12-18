import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/design_system/widgets/close_own_dialog.dart';

import '../../../support/widget_host.dart';

void main() {
  late BuildContext inDialog;
  late List<String?> returned;

  Future<void> open(WidgetTester tester) async {
    returned = [];
    await pumpHosted(tester, const Text('page'));
    unawaited(
      showDialog<String>(
        context: tester.element(find.text('page')),
        builder: (context) {
          inDialog = context;
          return const AlertDialog(content: Text('dialog'));
        },
      ).then(returned.add),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('on top, it should close the dialog with its result and leave '
      'the page', (tester) async {
    // Arrange
    await open(tester);

    // Act
    closeOwnDialog(inDialog, 'saved');
    await tester.pumpAndSettle();

    // Assert
    expect(find.text('dialog'), findsNothing);
    expect(find.text('page'), findsOneWidget);
    expect(returned, ['saved']);
  });

  testWidgets('under a question, it should close the dialog with its result '
      'and leave the question', (tester) async {
    // Arrange
    await open(tester);

    // Act, Assert
    await expectClosesUnderQuestion(
      tester,
      dialog: find.byType(AlertDialog),
      answerSave: () => closeOwnDialog(inDialog, 'saved'),
    );
    expect(find.text('page'), findsOneWidget);
    expect(returned, ['saved']);
  });
}
