import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/domain/entities/payment_method.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_status.dart';
import 'package:licoreria_system/features/sales/presentation/widgets/molecules/sale_list_row.dart';

import '../../../../../support/sales_fixtures.dart';
import '../../../../../support/widget_host.dart';

void main() {
  testWidgets('shows the number, the time, who and how, and the total', (
    tester,
  ) async {
    // Act
    await pumpHosted(
      tester,
      SaleListRow(
        sale: buildSale(
          receiptNumber: 7,
          payments: const [
            SalePayment(method: PaymentMethod.cash, amount: 2000),
            SalePayment(method: PaymentMethod.yape, amount: 1200),
          ],
        ),
        isSelected: false,
        onTap: () {},
      ),
    );

    // Assert
    expect(find.text('N° 7'), findsOneWidget);
    expect(find.text('10:00'), findsOneWidget);
    expect(find.text('Rosa · Mixto'), findsOneWidget);
    expect(find.text('S/ 32.00'), findsOneWidget);
    expect(find.text(SalesStrings.voidedChip), findsNothing);
  });

  testWidgets('BR-102: a voided sale is marked and its total struck through', (
    tester,
  ) async {
    // Act
    await pumpHosted(
      tester,
      SaleListRow(
        sale: buildSale(status: SaleStatus.voided),
        isSelected: false,
        onTap: () {},
      ),
    );

    // Assert
    expect(find.text(SalesStrings.voidedChip), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('S/ 32.00')).style?.decoration,
      TextDecoration.lineThrough,
    );
  });

  testWidgets('a tap picks it', (tester) async {
    // Arrange
    var tapped = false;
    await pumpHosted(
      tester,
      SaleListRow(
        sale: buildSale(),
        isSelected: true,
        onTap: () => tapped = true,
      ),
    );

    // Act
    await tester.tap(find.byType(SaleListRow));

    // Assert
    expect(tapped, isTrue);
  });
}
