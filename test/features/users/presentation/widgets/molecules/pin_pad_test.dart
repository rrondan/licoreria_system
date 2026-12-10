import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/presentation/widgets/molecules.dart';

import '../../../../../support/widget_host.dart';

void main() {
  late List<String> digits;
  late int deletes;

  setUp(() {
    digits = [];
    deletes = 0;
  });

  Future<void> pumpPad(WidgetTester tester, {bool enabled = true}) =>
      pumpHosted(
        tester,
        Center(
          child: PinPad(
            onDigit: digits.add,
            onDelete: () => deletes++,
            enabled: enabled,
          ),
        ),
      );

  testWidgets('should offer the ten digits and a delete key', (tester) async {
    await pumpPad(tester);

    for (var digit = 0; digit <= 9; digit++) {
      expect(find.text('$digit'), findsOneWidget);
    }
    expect(find.bySemanticsLabel(UsersStrings.deletePinDigit), findsOneWidget);
  });

  testWidgets('should report each digit tapped, in order', (tester) async {
    // Arrange
    await pumpPad(tester);

    // Act
    for (final digit in ['1', '0', '9']) {
      await tester.tap(find.text(digit));
    }

    // Assert
    expect(digits, ['1', '0', '9']);
  });

  testWidgets('should report the delete key', (tester) async {
    // Arrange
    await pumpPad(tester);

    // Act
    await tester.tap(find.byIcon(Icons.backspace_outlined));

    // Assert
    expect(deletes, 1);
  });

  testWidgets('should ignore every key while disabled', (tester) async {
    // Arrange
    await pumpPad(tester, enabled: false);

    // Act
    await tester.tap(find.text('5'), warnIfMissed: false);
    await tester.tap(
      find.byIcon(Icons.backspace_outlined),
      warnIfMissed: false,
    );

    // Assert
    expect(digits, isEmpty);
    expect(deletes, 0);
  });
}
