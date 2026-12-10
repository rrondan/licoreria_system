import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/cash/constants/cash_strings.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement_type.dart';
import 'package:licoreria_system/features/cash/presentation/widgets/organisms/close_session_dialog.dart';

import '../../../../../support/cash_fixtures.dart';
import '../../../../../support/widget_host.dart';

void main() {
  // 50.00 float + 20.00 deposit − 10.00 withdrawal = 60.00 expected.
  final session = buildOpenSession(
    movements: [
      buildCashMovement(id: 'm1', amount: 2000),
      buildCashMovement(
        id: 'm2',
        type: CashMovementType.withdrawal,
        amount: -1000,
      ),
    ],
  );

  Future<CashCountInput? Function()> show(WidgetTester tester) async {
    CashCountInput? result;
    await pumpHosted(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async =>
              result = await showCloseSessionDialog(context, session: session),
          child: const Text('show'),
        ),
      ),
    );
    await tester.tap(find.text('show'));
    await tester.pumpAndSettle();
    return () => result;
  }

  Finder counted() => find.widgetWithText(TextField, CashStrings.countedLabel);

  Finder closeButton() =>
      find.widgetWithText(FilledButton, CashStrings.closeSession);

  testWidgets('should show how the expected cash adds up', (tester) async {
    // Act
    await show(tester);

    // Assert
    expect(find.text(CashStrings.expectedAmount), findsOneWidget);
    expect(find.text('S/ 60.00'), findsOneWidget);
  });

  testWidgets('should show the variance as she types, and "Cuadra" at '
      'zero', (tester) async {
    // Arrange
    await show(tester);

    // Act
    await tester.enterText(counted(), '59.50');
    await tester.pump();

    // Assert
    expect(find.text('-S/ 0.50'), findsOneWidget);

    // Act
    await tester.enterText(counted(), '60');
    await tester.pump();

    // Assert
    expect(find.text(CashStrings.balanced), findsOneWidget);
  });

  testWidgets('BR-78: a count that balances closes with one press, and '
      'returns the one total and the note', (tester) async {
    // Arrange
    final result = await show(tester);

    // Act
    await tester.enterText(counted(), '60');
    await tester.enterText(
      find.widgetWithText(TextField, CashStrings.notesLabel),
      ' Todo en orden ',
    );
    await tester.tap(closeButton());
    await tester.pumpAndSettle();

    // Assert
    expect(result(), (countedAmount: 6000, notes: 'Todo en orden'));
  });

  testWidgets('BR-72: a shortfall warns with both amounts, and closes once '
      'she confirms', (tester) async {
    // Arrange
    final result = await show(tester);
    await tester.enterText(counted(), '59.50');
    await tester.enterText(
      find.widgetWithText(TextField, CashStrings.notesLabel),
      ' Faltó medio sol ',
    );

    // Act — the first press warns.
    await tester.tap(closeButton());
    await tester.pumpAndSettle();

    // Assert
    expect(
      find.text(
        'Faltan S/ 0.50: el sistema esperaba S/ 60.00 y contaste S/ 59.50. '
        'Revisa el conteo o cierra igual.',
      ),
      findsOneWidget,
    );
    expect(result(), isNull);

    // Act — the second press confirms.
    await tester.tap(
      find.widgetWithText(FilledButton, CashStrings.varianceConfirm),
    );
    await tester.pumpAndSettle();

    // Assert — stored as typed, never adjusted.
    expect(result(), (countedAmount: 5950, notes: 'Faltó medio sol'));
  });

  testWidgets('BR-72: a surplus says "Sobran"', (tester) async {
    // Arrange
    await show(tester);
    await tester.enterText(counted(), '61');

    // Act
    await tester.tap(closeButton());
    await tester.pumpAndSettle();

    // Assert
    expect(find.textContaining('Sobran S/ 1.00'), findsOneWidget);
  });

  testWidgets('BR-72: editing the count withdraws the warning', (tester) async {
    // Arrange
    await show(tester);
    await tester.enterText(counted(), '6');
    await tester.tap(closeButton());
    await tester.pumpAndSettle();

    // Act — she spots the typo.
    await tester.enterText(counted(), '60');
    await tester.pumpAndSettle();

    // Assert
    expect(find.textContaining('Faltan'), findsNothing);
    expect(closeButton(), findsOneWidget);
    expect(
      find.widgetWithText(FilledButton, CashStrings.varianceConfirm),
      findsNothing,
    );
  });

  testWidgets('should not close without a count, and say so under the '
      'count (ADR-0039)', (tester) async {
    // Arrange
    final result = await show(tester);

    // Act
    await tester.tap(
      find.widgetWithText(FilledButton, CashStrings.closeSession),
    );
    await tester.pumpAndSettle();

    // Assert
    expect(
      find.descendant(
        of: find.widgetWithText(TextFormField, CashStrings.countedLabel),
        matching: find.text(CashStrings.validationAmountInvalid),
      ),
      findsOneWidget,
    );
    expect(result(), isNull);
  });

  testWidgets('BR-78: should close with a count of zero, once confirmed', (
    tester,
  ) async {
    // Arrange
    final result = await show(tester);
    await tester.enterText(counted(), '0');

    // Act — zero against 60.00 expected is a shortfall: warn, then confirm.
    await tester.tap(closeButton());
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(FilledButton, CashStrings.varianceConfirm),
    );
    await tester.pumpAndSettle();

    // Assert
    expect(result(), (countedAmount: 0, notes: null));
  });
}
