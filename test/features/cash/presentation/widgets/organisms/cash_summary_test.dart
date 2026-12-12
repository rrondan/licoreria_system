import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/cash/constants/cash_strings.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement_type.dart';
import 'package:licoreria_system/features/cash/presentation/widgets/organisms/cash_summary.dart';

import '../../../../../support/cash_fixtures.dart';
import '../../../../../support/widget_host.dart';

void main() {
  testWidgets('BR-71: should add the float and each kind of movement up to '
      'the expected cash', (tester) async {
    // Arrange
    final session = buildOpenSession(
      movements: [
        buildCashMovement(id: 'm1', type: CashMovementType.sale, amount: 2500),
        buildCashMovement(id: 'm2', amount: 1000),
        buildCashMovement(
          id: 'm3',
          type: CashMovementType.withdrawal,
          amount: -3000,
        ),
      ],
    );

    // Act
    await pumpHosted(tester, CashSummary(session: session));

    // Assert
    expect(find.text('S/ 50.00'), findsOneWidget);
    expect(find.text('S/ 25.00'), findsOneWidget);
    expect(find.text('S/ 10.00'), findsOneWidget);
    expect(find.text('-S/ 30.00'), findsOneWidget);
    expect(find.text('S/ 55.00'), findsOneWidget);
    expect(find.text(CashStrings.otherMovements), findsNothing);
  });

  testWidgets('should show the other kinds in one line when there are '
      'any', (tester) async {
    // Arrange
    final session = buildOpenSession(
      movements: [
        buildCashMovement(
          type: CashMovementType.returnableRefund,
          amount: -200,
        ),
      ],
    );

    // Act
    await pumpHosted(tester, CashSummary(session: session));

    // Assert
    expect(find.text(CashStrings.otherMovements), findsOneWidget);
    expect(find.text('-S/ 2.00'), findsOneWidget);
  });

  testWidgets('BR-24: a voided sale\'s cash has its own line, out of the '
      'expected', (tester) async {
    // Arrange
    final session = buildOpenSession(
      movements: [
        buildCashMovement(id: 'm1', type: CashMovementType.sale, amount: 3200),
        buildCashMovement(
          id: 'm2',
          type: CashMovementType.voidSale,
          amount: -3200,
          reason: 'Error',
        ),
      ],
    );

    // Act
    await pumpHosted(tester, CashSummary(session: session));

    // Assert
    expect(find.text(CashStrings.voids), findsOneWidget);
    expect(find.text('-S/ 32.00'), findsOneWidget);
    expect(find.text(CashStrings.otherMovements), findsNothing);
    expect(find.text('S/ 50.00'), findsNWidgets(2));
  });

  group('UX review: the cash sales line', () {
    final session = buildOpenSession(
      movements: [
        buildCashMovement(id: 'm1', type: CashMovementType.sale, amount: 2500),
        buildCashMovement(id: 'm2', type: CashMovementType.sale, amount: 1500),
      ],
    );

    testWidgets('should count the cash sales and link to the Ventas tab', (
      tester,
    ) async {
      // Arrange
      var seen = 0;

      // Act
      await pumpHosted(
        tester,
        CashSummary(session: session, onSeeSales: () => seen++),
      );
      await tester.tap(find.text(CashStrings.seeSales));

      // Assert
      expect(find.text('Ventas en efectivo (2)'), findsOneWidget);
      expect(seen, 1);
    });

    testWidgets('should hide the link when there is nowhere to go, as in '
        'the close dialog', (tester) async {
      // Act
      await pumpHosted(tester, CashSummary(session: session));

      // Assert
      expect(find.text('Ventas en efectivo (2)'), findsOneWidget);
      expect(
        find.widgetWithText(TextButton, CashStrings.seeSales),
        findsNothing,
      );
    });
  });

  testWidgets('BR-81: what customers paid of their tab has its own '
      'line', (tester) async {
    // Arrange
    final session = buildOpenSession(
      movements: [
        buildCashMovement(
          type: CashMovementType.tabPayment,
          amount: 2000,
          reason: null,
        ),
      ],
    );

    // Act
    await pumpHosted(tester, CashSummary(session: session));

    // Assert
    expect(find.text(CashStrings.tabPayments), findsOneWidget);
    expect(find.text('S/ 20.00'), findsOneWidget);
    expect(find.text(CashStrings.otherMovements), findsNothing);
    expect(find.text('S/ 70.00'), findsOneWidget);
  });
}
