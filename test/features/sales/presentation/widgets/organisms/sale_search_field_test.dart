import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/sales/presentation/widgets/widgets.dart';

import '../../../../../support/widget_host.dart';

/// The field the scanner types into keeps the focus under the mouse. On
/// Windows, the store's PC, Flutter takes it away at any click outside.
void main() {
  late TextEditingController controller;
  late FocusNode sale;
  late FocusNode other;

  setUp(() {
    controller = TextEditingController();
    sale = FocusNode();
    other = FocusNode();
  });

  tearDown(() {
    controller.dispose();
    sale.dispose();
    other.dispose();
  });

  Future<void> pumpField(WidgetTester tester) async {
    await pumpHosted(
      tester,
      Column(
        children: [
          SaleSearchField(
            controller: controller,
            focusNode: sale,
            onChanged: (_) {},
            onSubmitted: (_) {},
          ),
          TextField(focusNode: other),
          const Text('outside'),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(sale.hasPrimaryFocus, isTrue);
  }

  testWidgets('a click outside any field should leave the focus in it', (
    tester,
  ) async {
    // Arrange
    await pumpField(tester);

    // Act
    await tester.tap(find.text('outside'), kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();

    // Assert
    expect(sale.hasPrimaryFocus, isTrue);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('a click on another field should move the focus there', (
    tester,
  ) async {
    // Arrange
    await pumpField(tester);

    // Act
    await tester.tap(
      find.byWidgetPredicate((w) => w is TextField && w.focusNode == other),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();

    // Assert
    expect(other.hasPrimaryFocus, isTrue);
    expect(sale.hasPrimaryFocus, isFalse);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));
}
