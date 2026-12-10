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
}
