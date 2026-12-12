import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/boleta/boleta.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_line.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';
import 'package:licoreria_system/features/sales/presentation/widgets/organisms/sale_detail_pane.dart';

import '../../../../../support/boleta_fixtures.dart';
import '../../../../../support/sales_fixtures.dart';
import '../../../../../support/widget_host.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    String? whyCannotVoid,
    bool isVoiding = false,
    bool isReprinting = false,
    VoidCallback? onVoid,
    VoidCallback? onReprint,
    Boleta? boleta,
  }) => pumpHosted(
    tester,
    Row(
      children: [
        const Spacer(),
        SaleDetailPane(
          sale: buildSale(
            total: 3800,
            boleta: boleta,
            lines: [
              rumLine,
              const SaleLine(
                productName: 'Botella 650ml retornable',
                packagingName: 'Unidad',
                packagingQuantity: 12,
                unitPrice: 50,
                appliedChilledSurcharge: 0,
                subtotal: 600,
                isReturnableLine: true,
              ),
            ],
          ),
          whyCannotVoid: whyCannotVoid,
          isVoiding: isVoiding,
          onVoid: onVoid ?? () {},
          isReprinting: isReprinting,
          onReprint: onReprint ?? () {},
          isSavingBoleta: false,
          onBoleta: () {},
        ),
      ],
    ),
  );

  testWidgets('BR-100: shows each line as sold, the deposit marked', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('Ron Cartavio 750ml'), findsOneWidget);
    expect(find.text('Botella 650ml retornable'), findsOneWidget);
    expect(find.text(SalesStrings.depositBadge), findsOneWidget);
    expect(find.text('S/ 38.00'), findsNWidgets(2));
  });

  testWidgets("BR-42: shows the Boleta, and the customer's DNI when there "
      'is one', (tester) async {
    await pump(tester, boleta: testBoleta);
    expect(find.text('Boleta 001-000046'), findsOneWidget);

    await pump(
      tester,
      boleta: testBoleta.copyWith(customerIdNumber: '01234567'),
    );
    expect(find.text('Boleta 001-000046 · DNI 01234567'), findsOneWidget);
  });

  testWidgets('"Anular venta" calls back', (tester) async {
    // Arrange
    var voided = false;
    await pump(tester, onVoid: () => voided = true);

    // Act
    await tester.tap(find.text(SalesStrings.voidAction));

    // Assert
    expect(voided, isTrue);
  });

  testWidgets('ADR-0027: "Reimprimir ticket" calls back', (tester) async {
    // Arrange
    var reprinted = false;
    await pump(tester, onReprint: () => reprinted = true);

    // Act
    await tester.tap(find.text(SalesStrings.reprintAction));

    // Assert
    expect(reprinted, isTrue);
  });

  testWidgets('locks "Reimprimir ticket" while it is being queued', (
    tester,
  ) async {
    // Arrange
    var reprinted = false;
    await pump(tester, isReprinting: true, onReprint: () => reprinted = true);

    // Act
    await tester.tap(find.text(SalesStrings.reprintAction));

    // Assert
    expect(reprinted, isFalse);
  });

  testWidgets('says why she cannot void it instead of the button', (
    tester,
  ) async {
    await pump(tester, whyCannotVoid: SalesStrings.cannotVoidOthers);
    expect(find.text(SalesStrings.cannotVoidOthers), findsOneWidget);
    expect(find.text(SalesStrings.voidAction), findsNothing);
  });

  testWidgets('locks the button while voiding', (tester) async {
    await pump(tester, isVoiding: true);
    expect(find.text(SalesStrings.voiding), findsOneWidget);
    expect(
      tester
          .widget<OutlinedButton>(
            find.ancestor(
              of: find.text(SalesStrings.voiding),
              matching: find.byType(OutlinedButton),
            ),
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets('F9: a sale on the tab says whose', (tester) async {
    await pumpHosted(
      tester,
      Row(
        children: [
          const Spacer(),
          SaleDetailPane(
            sale: buildSale(
              customerName: 'Cliente Uno',
              payments: const [
                SalePayment(method: PaymentMethod.tab, amount: 3200),
              ],
            ),
            whyCannotVoid: null,
            isVoiding: false,
            onVoid: () {},
            isReprinting: false,
            onReprint: () {},
            isSavingBoleta: false,
            onBoleta: () {},
          ),
        ],
      ),
    );
    expect(find.text('Fiado'), findsOneWidget);
    expect(find.textContaining('Cliente Uno'), findsOneWidget);
  });
}
