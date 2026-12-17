import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/cash/constants/cash_strings.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement_type.dart';
import 'package:licoreria_system/features/cash/presentation/widgets/molecules.dart';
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

  group('BR-71, BR-63: what was paid for external withdrawals', () {
    List<CashMovement> movements({
      bool withExits = true,
      bool withRefund = false,
    }) => [
      buildCashMovement(id: 'm1', amount: 1000),
      if (withExits) ...[
        buildCashMovement(
          id: 'm2',
          type: CashMovementType.externalWithdrawal,
          amount: 1250,
          reason: 'Para el vecino',
        ),
        buildCashMovement(
          id: 'm3',
          type: CashMovementType.externalWithdrawal,
          amount: 750,
          reason: 'Para la vecina',
        ),
      ],
      buildCashMovement(
        id: 'm4',
        type: CashMovementType.withdrawal,
        amount: -300,
      ),
      if (withRefund)
        buildCashMovement(
          id: 'm5',
          type: CashMovementType.returnableRefund,
          amount: -200,
          reason: null,
        ),
    ];

    /// Every line, top to bottom. The last one is the expected cash.
    Future<List<(String, int)>> linesOf(
      WidgetTester tester,
      List<CashMovement> movements,
    ) async {
      await pumpHosted(
        tester,
        CashSummary(session: buildOpenSession(movements: movements)),
      );
      return [
        for (final row in tester.widgetList<CashTotalRow>(
          find.byType(CashTotalRow),
        ))
          (row.label, row.amount),
      ];
    }

    testWidgets('should have their own line, between the deposits and the '
        'withdrawals', (tester) async {
      expect(await linesOf(tester, movements()), [
        ('Monto inicial', 5000),
        ('Ventas en efectivo (0)', 0),
        ('Ingresos', 1000),
        ('Salidas externas', 2000),
        ('Retiros', -300),
        ('Monto esperado', 7700),
      ]);
    });

    testWidgets('should have no line when there are none', (tester) async {
      final lines = await linesOf(tester, movements(withExits: false));
      expect(
        lines.map((line) => line.$1),
        isNot(
          anyOf(contains('Salidas externas'), contains('Otros movimientos')),
        ),
      );
    });

    testWidgets('should stay out of "Otros movimientos", and the lines should '
        'add up to the expected cash', (tester) async {
      // Act
      final lines = await linesOf(tester, movements(withRefund: true));

      // Assert
      expect(lines, contains(('Salidas externas', 2000)));
      expect(lines, contains(('Otros movimientos', -200)));
      expect(
        lines.take(lines.length - 1).fold(0, (sum, line) => sum + line.$2),
        lines.last.$2,
      );
    });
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
