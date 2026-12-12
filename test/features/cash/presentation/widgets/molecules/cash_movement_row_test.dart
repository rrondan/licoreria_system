import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/features/cash/constants/cash_strings.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement_type.dart';
import 'package:licoreria_system/features/cash/presentation/widgets/molecules/cash_movement_row.dart';

import '../../../../../support/cash_fixtures.dart';
import '../../../../../support/widget_host.dart';

void main() {
  testWidgets('BR-112: should show when, what, why, who and how much', (
    tester,
  ) async {
    // Act
    await pumpHosted(
      tester,
      CashMovementRow(
        movement: buildCashMovement(
          type: CashMovementType.withdrawal,
          amount: -3000,
          reason: 'Pago al proveedor',
        ),
        userName: 'Luis',
      ),
    );

    // Assert
    expect(find.text('10:00'), findsOneWidget);
    expect(find.text(CashStrings.typeWithdrawal), findsOneWidget);
    expect(find.text('Pago al proveedor · Luis'), findsOneWidget);
    final amount = tester.widget<Text>(find.text('-S/ 30.00'));
    expect(amount.style?.color, AppColors.danger);
  });

  testWidgets('should show money coming in in green', (tester) async {
    // Act
    await pumpHosted(
      tester,
      CashMovementRow(movement: buildCashMovement(), userName: 'Rosa'),
    );

    // Assert
    final amount = tester.widget<Text>(find.text('S/ 10.00'));
    expect(amount.style?.color, AppColors.success);
  });

  testWidgets('UX review: a void names the sale it undid', (tester) async {
    // Act
    await pumpHosted(
      tester,
      CashMovementRow(
        movement: buildCashMovement(
          type: CashMovementType.voidSale,
          amount: -3200,
          reason: 'Error',
        ),
        userName: 'Rosa',
        receiptNumber: 12,
      ),
    );

    // Assert
    expect(find.text('Anulación · Venta N° 12'), findsOneWidget);
  });

  testWidgets('a void with no receipt number falls back to the type', (
    tester,
  ) async {
    // Act
    await pumpHosted(
      tester,
      CashMovementRow(
        movement: buildCashMovement(
          type: CashMovementType.voidSale,
          amount: -3200,
          reason: 'Error',
        ),
        userName: 'Rosa',
      ),
    );

    // Assert
    expect(
      find.text(CashMovementRow.labelOf(CashMovementType.voidSale)),
      findsOneWidget,
    );
  });

  test('should name every type', () {
    for (final type in CashMovementType.values) {
      expect(CashMovementRow.labelOf(type), isNotEmpty);
    }
  });

  testWidgets('BR-83: a tab payment, and the void of one, name the '
      'customer', (tester) async {
    // Act
    await pumpHosted(
      tester,
      Column(
        children: [
          CashMovementRow(
            movement: buildCashMovement(
              type: CashMovementType.tabPayment,
              amount: 2000,
              reason: null,
            ),
            userName: 'Rosa',
            tabCustomerName: 'Cliente Uno',
          ),
          CashMovementRow(
            movement: buildCashMovement(
              id: 'movement-2',
              type: CashMovementType.voidSale,
              amount: -2000,
              reason: 'Error',
            ),
            userName: 'Rosa',
            tabCustomerName: 'Cliente Uno',
          ),
        ],
      ),
    );

    // Assert
    expect(find.text('Cobro de fiado · Cliente Uno'), findsOneWidget);
    expect(
      find.text('Anulación · Cobro de fiado de Cliente Uno'),
      findsOneWidget,
    );
  });
}
