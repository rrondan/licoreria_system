import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/domain/entities/payment_method.dart';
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
  }) async {
    await pumpHosted(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            final input = await showVoidSaleDialog(
              context,
              sale: buildSale(payments: payments),
              expectedCash: 10000,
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
}
