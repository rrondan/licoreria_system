import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/cash/constants/cash_strings.dart';
import 'package:licoreria_system/features/cash/presentation/widgets/organisms/open_session_dialog.dart';

import '../../../../../support/widget_host.dart';

void main() {
  Future<int? Function()> show(
    WidgetTester tester, {
    required bool afterSignIn,
  }) async {
    int? result;
    await pumpHosted(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async => result = await showOpenSessionDialog(
            context,
            afterSignIn: afterSignIn,
          ),
          child: const Text('show'),
        ),
      ),
    );
    await tester.tap(find.text('show'));
    await tester.pumpAndSettle();
    return () => result;
  }

  testWidgets('should return the float in céntimos', (tester) async {
    // Arrange
    final result = await show(tester, afterSignIn: false);

    // Act
    await tester.enterText(find.byType(TextField), '50.50');
    await tester.tap(
      find.widgetWithText(FilledButton, CashStrings.openSession),
    );
    await tester.pumpAndSettle();

    // Assert
    expect(result(), 5050);
  });

  testWidgets('should refuse text that is not an amount', (tester) async {
    // Arrange
    await show(tester, afterSignIn: false);

    // Act
    await tester.enterText(find.byType(TextField), '5..0');
    await tester.tap(
      find.widgetWithText(FilledButton, CashStrings.openSession),
    );
    await tester.pumpAndSettle();

    // Assert
    expect(find.text(CashStrings.validationAmountInvalid), findsOneWidget);
  });

  testWidgets('BR-70: should refuse a float of zero and stay open', (
    tester,
  ) async {
    // Arrange
    final result = await show(tester, afterSignIn: false);

    // Act
    await tester.enterText(find.byType(TextField), '0');
    await tester.tap(
      find.widgetWithText(FilledButton, CashStrings.openSession),
    );
    await tester.pumpAndSettle();

    // Assert
    expect(find.text(CashStrings.validationAmountPositive), findsOneWidget);
    expect(find.text(CashStrings.openTitle), findsWidgets);
    expect(result(), isNull);
  });

  testWidgets('BR-75: should offer "Ahora no" after a sign-in, and return '
      'nothing', (tester) async {
    // Arrange
    final result = await show(tester, afterSignIn: true);

    // Act
    await tester.tap(find.text(CashStrings.notNow));
    await tester.pumpAndSettle();

    // Assert
    expect(result(), isNull);
    expect(find.text(CashStrings.openTitle), findsNothing);
  });

  testWidgets('should read "Cancelar" from the cash screen', (tester) async {
    // Act
    await show(tester, afterSignIn: false);

    // Assert
    expect(find.text(CashStrings.cancel), findsOneWidget);
    expect(find.text(CashStrings.notNow), findsNothing);
  });
}
