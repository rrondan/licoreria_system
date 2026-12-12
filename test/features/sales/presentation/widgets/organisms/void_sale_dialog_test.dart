import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';
import 'package:licoreria_system/features/sales/presentation/widgets/organisms/void_sale_dialog.dart';

import '../../../../../support/sales_fixtures.dart';
import '../../../../../support/widget_host.dart';

void main() {
  /// Opens the dialog over a button; [onClosed] gets what it returned.
  Future<void> openDialog(
    WidgetTester tester, {
    List<SalePayment>? payments,
    ValueChanged<VoidSaleInput?>? onClosed,
    int expectedCash = 10000,
    String initialReason = '',
    bool overdrawRefused = false,
  }) async {
    await pumpHosted(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            final input = await showVoidSaleDialog(
              context,
              sale: buildSale(payments: payments, customerName: 'Cliente Uno'),
              expectedCash: expectedCash,
              initialReason: initialReason,
              overdrawRefused: overdrawRefused,
            );
            onClosed?.call(input);
          },
          child: const Text('open'),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('a sale paid by Plin only gives nothing back from the drawer', (
    tester,
  ) async {
    await openDialog(
      tester,
      payments: const [SalePayment(method: PaymentMethod.plin, amount: 3200)],
    );
    expect(find.textContaining('en efectivo'), findsNothing);
    expect(find.text('S/ 32.00 por Plin, fuera del sistema'), findsOneWidget);
  });

  testWidgets('BR-24: a sale all on the tab gives nothing back, and says whose '
      'debt goes down', (tester) async {
    await openDialog(
      tester,
      payments: const [SalePayment(method: PaymentMethod.tab, amount: 3200)],
    );
    expect(find.text(SalesStrings.refundTitle), findsNothing);
    expect(find.text('S/ 32.00 de la cuenta de Cliente Uno'), findsOneWidget);
    // It may be paid already: then there is no debt for it to come off.
    expect(find.text('Se quita del fiado'), findsOneWidget);
    expect(find.text('Si ya lo pagó, queda a su favor.'), findsOneWidget);
  });

  testWidgets('with a reason it returns it trimmed', (tester) async {
    // Arrange
    VoidSaleInput? result;
    await openDialog(tester, onClosed: (input) => result = input);

    // Act
    await tester.enterText(find.byType(TextFormField), '  Error  ');
    await tester.tap(
      find.widgetWithText(FilledButton, SalesStrings.voidAction),
    );
    await tester.pumpAndSettle();

    // Assert
    expect(result, (reason: 'Error', allowOverdraw: false));
  });

  testWidgets('Cancelar returns nothing', (tester) async {
    // Arrange
    var closed = false;
    VoidSaleInput? result;
    await openDialog(
      tester,
      onClosed: (input) {
        closed = true;
        result = input;
      },
    );

    // Act
    await tester.tap(find.text(SalesStrings.cancel));
    await tester.pumpAndSettle();

    // Assert
    expect(closed, isTrue);
    expect(result, isNull);
  });

  group('PR #11 review, suggestion 10', () {
    testWidgets('INV-13: a blank reason stays in the dialog with its error', (
      tester,
    ) async {
      // Arrange
      var closed = false;
      await openDialog(tester, onClosed: (_) => closed = true);

      // Act
      await tester.enterText(find.byType(TextFormField), '   ');
      await tester.tap(
        find.widgetWithText(FilledButton, SalesStrings.voidAction),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(closed, isFalse);
      expect(find.text(SalesStrings.voidReasonRequired), findsOneWidget);
    });

    testWidgets('BR-77: the first press warns; the second confirms and '
        'says so', (tester) async {
      // Arrange: S/ 32.00 to give back, S/ 20.00 expected.
      VoidSaleInput? result;
      await openDialog(
        tester,
        expectedCash: 2000,
        onClosed: (input) => result = input,
      );
      await tester.enterText(find.byType(TextFormField), 'Error');

      // Act
      await tester.tap(
        find.widgetWithText(FilledButton, SalesStrings.voidAction),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(result, isNull);
      expect(find.text(SalesStrings.voidOverdrawConfirm), findsOneWidget);

      // Act
      await tester.tap(find.text(SalesStrings.voidOverdrawConfirm));
      await tester.pumpAndSettle();

      // Assert
      expect(result, (reason: 'Error', allowOverdraw: true));
    });

    testWidgets('reopened after a BR-77 refusal: her reason is in it and the '
        'first press confirms', (tester) async {
      // Arrange: the screen still thinks the drawer has enough.
      VoidSaleInput? result;
      await openDialog(
        tester,
        initialReason: 'Cobro duplicado',
        overdrawRefused: true,
        onClosed: (input) => result = input,
      );

      // Assert
      expect(find.text('Cobro duplicado'), findsOneWidget);
      expect(find.text(SalesStrings.voidOverdrawConfirm), findsOneWidget);

      // Act
      await tester.tap(find.text(SalesStrings.voidOverdrawConfirm));
      await tester.pumpAndSettle();

      // Assert
      expect(result, (reason: 'Cobro duplicado', allowOverdraw: true));
    });
  });
}
