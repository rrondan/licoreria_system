import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/design_system/forms/text_limits.dart';

/// BR-119: the counter appears only near the limit.
void main() {
  late BuildContext context;

  Future<void> captureContext(WidgetTester tester) => tester.pumpWidget(
    Builder(
      builder: (built) {
        context = built;
        return const SizedBox();
      },
    ),
  );

  Widget? counter(int currentLength, int? maxLength) => TextLimits.counter(
    context,
    currentLength: currentLength,
    isFocused: true,
    maxLength: maxLength,
  );

  testWidgets('should hide the counter below 80% of the limit', (tester) async {
    // Arrange
    await captureContext(tester);

    // Act
    final shown = counter(47, TextLimits.name);

    // Assert
    expect(shown, isNull);
  });

  testWidgets('should show the count from 80% of the limit', (tester) async {
    // Arrange
    await captureContext(tester);

    // Act
    final shown = counter(48, TextLimits.name);

    // Assert
    expect(shown, isA<Text>());
    expect((shown! as Text).data, '48/60');
  });

  group('returnableCount — BR-119', () {
    /// [text] pasted into an empty field.
    String typed(String text) => TextLimits.returnableCount
        .fold(
          TextEditingValue(
            text: text,
            selection: TextSelection.collapsed(offset: text.length),
          ),
          (value, formatter) =>
              formatter.formatEditUpdate(TextEditingValue.empty, value),
        )
        .text;

    test('takes digits only', () {
      expect(typed('-3'), '3');
      expect(typed('+1a2.5'), '125');
    });

    test('takes 12 digits, past the 6 of a whole number', () {
      expect(typed('1234567890123'), '123456789012');
      expect(typed('11999988'), '11999988');
    });
  });

  testWidgets('should show nothing on a field without a limit', (tester) async {
    // Arrange
    await captureContext(tester);

    // Act
    final shown = counter(500, null);

    // Assert
    expect(shown, isNull);
  });
}
