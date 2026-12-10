import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/cash/constants/cash_strings.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement_type.dart';
import 'package:licoreria_system/features/cash/presentation/widgets/organisms/cash_movement_dialog.dart';

import '../../../../../support/widget_host.dart';

void main() {
  Future<CashMovementInput? Function()> show(
    WidgetTester tester, {
    CashMovementType type = CashMovementType.withdrawal,
    int expectedAmount = 5000,
  }) async {
    CashMovementInput? result;
    await pumpHosted(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async => result = await showCashMovementDialog(
            context,
            type: type,
            expectedAmount: expectedAmount,
          ),
          child: const Text('show'),
        ),
      ),
    );
    await tester.tap(find.text('show'));
    await tester.pumpAndSettle();
    return () => result;
  }

  Future<void> fill(WidgetTester tester, String amount, String reason) async {
    await tester.enterText(
      find.widgetWithText(TextField, CashStrings.amountLabel),
      amount,
    );
    await tester.enterText(
      find.widgetWithText(TextField, CashStrings.reasonLabel),
      reason,
    );
  }

  Finder button(String label) => find.widgetWithText(FilledButton, label);

  testWidgets('should return a withdrawal within the expected cash', (
    tester,
  ) async {
    // Arrange
    final result = await show(tester);

    // Act
    await fill(tester, '30', ' Pago al proveedor ');
    await tester.tap(button(CashStrings.save));
    await tester.pumpAndSettle();

    // Assert
    expect(result(), (
      amount: 3000,
      reason: 'Pago al proveedor',
      allowOverdraw: false,
    ));
  });

  testWidgets('BR-73: should ask for the reason', (tester) async {
    // Arrange
    final result = await show(tester, type: CashMovementType.cashDeposit);

    // Act
    await fill(tester, '20', '  ');
    await tester.tap(button(CashStrings.save));
    await tester.pumpAndSettle();

    // Assert
    expect(find.text(CashStrings.validationReasonRequired), findsOneWidget);
    expect(result(), isNull);
  });

  testWidgets('should refuse an amount of zero', (tester) async {
    // Arrange
    await show(tester);

    // Act
    await fill(tester, '0', 'Pago');
    await tester.tap(button(CashStrings.save));
    await tester.pumpAndSettle();

    // Assert
    expect(find.text(CashStrings.validationAmountPositive), findsOneWidget);
  });

  testWidgets('ADR-0039: should show both errors at once, each under its own '
      'field', (tester) async {
    // Arrange
    final result = await show(tester);

    // Act — a zero amount and no reason, one press.
    await fill(tester, '0', '');
    await tester.tap(button(CashStrings.save));
    await tester.pumpAndSettle();

    // Assert
    expect(
      find.descendant(
        of: find.widgetWithText(TextFormField, CashStrings.amountLabel),
        matching: find.text(CashStrings.validationAmountPositive),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.widgetWithText(TextFormField, CashStrings.reasonLabel),
        matching: find.text(CashStrings.validationReasonRequired),
      ),
      findsOneWidget,
    );
    expect(result(), isNull);
  });

  testWidgets('ADR-0039: an error goes away as soon as the field is fixed', (
    tester,
  ) async {
    // Arrange
    await show(tester);
    await fill(tester, '0', '');
    await tester.tap(button(CashStrings.save));
    await tester.pumpAndSettle();

    // Act — no second press of Save.
    await tester.enterText(
      find.widgetWithText(TextField, CashStrings.amountLabel),
      '15',
    );
    await tester.pumpAndSettle();

    // Assert
    expect(find.text(CashStrings.validationAmountPositive), findsNothing);
    expect(find.text(CashStrings.validationReasonRequired), findsOneWidget);
  });

  testWidgets('BR-77: should warn on a withdrawal larger than the expected '
      'cash, and return it once she confirms', (tester) async {
    // Arrange
    final result = await show(tester);
    await fill(tester, '90', 'Pago');

    // Act — first press warns
    await tester.tap(button(CashStrings.save));
    await tester.pumpAndSettle();

    // Assert
    expect(find.textContaining('S/ 50.00'), findsOneWidget);
    expect(result(), isNull);

    // Act — second press confirms
    await tester.tap(button(CashStrings.overdrawConfirm));
    await tester.pumpAndSettle();

    // Assert
    expect(result(), (amount: 9000, reason: 'Pago', allowOverdraw: true));
  });

  testWidgets('BR-77: editing the amount withdraws the warning', (
    tester,
  ) async {
    // Arrange
    await show(tester);
    await fill(tester, '90', 'Pago');
    await tester.tap(button(CashStrings.save));
    await tester.pumpAndSettle();

    // Act
    await tester.enterText(
      find.widgetWithText(TextField, CashStrings.amountLabel),
      '9',
    );
    await tester.pumpAndSettle();

    // Assert
    expect(button(CashStrings.save), findsOneWidget);
    expect(button(CashStrings.overdrawConfirm), findsNothing);
  });

  testWidgets('a cash deposit never warns', (tester) async {
    // Arrange
    final result = await show(tester, type: CashMovementType.cashDeposit);

    // Act
    await fill(tester, '900', 'Sencillo');
    await tester.tap(button(CashStrings.save));
    await tester.pumpAndSettle();

    // Assert
    expect(find.text(CashStrings.depositTitle), findsNothing);
    expect(result()?.amount, 90000);
  });
}
