import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/boleta/undocumented_sales.dart';
import 'package:licoreria_system/core/constants/boleta_strings.dart';
import 'package:licoreria_system/features/cash/constants/cash_strings.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement_type.dart';
import 'package:licoreria_system/features/cash/domain/entities/open_cash_session.dart';
import 'package:licoreria_system/features/cash/presentation/widgets/organisms/close_session_dialog.dart';

import '../../../../../support/boleta_fixtures.dart';
import '../../../../../support/cash_fixtures.dart';
import '../../../../../support/widget_host.dart';

void main() {
  // 50.00 float + 20.00 deposit − 10.00 withdrawal = 60.00 expected.
  final movements = [
    buildCashMovement(id: 'm1', amount: 2000),
    buildCashMovement(
      id: 'm2',
      type: CashMovementType.withdrawal,
      amount: -1000,
    ),
  ];
  final session = buildOpenSession(movements: movements);

  Future<CashCountInput? Function()> show(
    WidgetTester tester, {
    OpenCashSession? of,
    UndocumentedSales undocumented = noUndocumentedSales,
    String? refusal,
    Future<String?>? answer,
  }) async {
    CashCountInput? result;
    await pumpHosted(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => showCloseSessionDialog(
            context,
            session: (of ?? session).copyWith(undocumented: undocumented),
            onSubmit: (count) async {
              result = count;
              return answer ?? refusal;
            },
          ),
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

  testWidgets('BR-71, BR-63: should show what was paid for external '
      'withdrawals', (tester) async {
    // Act
    await show(
      tester,
      of: buildOpenSession(
        movements: [
          ...movements,
          buildCashMovement(
            id: 'm3',
            type: CashMovementType.externalWithdrawal,
            amount: 1250,
            reason: 'Para el vecino',
          ),
        ],
      ),
    );

    // Assert
    expect(find.text('Salidas externas'), findsOneWidget);
    expect(find.text('S/ 12.50'), findsOneWidget);
    expect(find.text('S/ 72.50'), findsOneWidget);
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
    expect(result(), (
      countedAmount: 6000,
      notes: 'Todo en orden',
      consolidatedBoleta: null,
    ));
  });

  testWidgets('going back while it saves keeps the dialog until the answer, '
      'and never closes the page behind', (tester) async {
    // Arrange
    final answer = Completer<String?>();
    await show(tester, answer: answer.future);
    await tester.enterText(counted(), '60');
    await tester.tap(closeButton());
    await tester.pump();

    // Act
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.tap(find.text(CashStrings.cancel));
    await tester.pumpAndSettle();

    // Assert
    expect(find.byType(AlertDialog), findsOneWidget);

    // Act
    answer.complete(null);
    await tester.pumpAndSettle();

    // Assert
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('show'), findsOneWidget);
  });

  testWidgets('a question opened over it while it saves stays, and the dialog '
      'closes itself', (tester) async {
    // Arrange
    final answer = Completer<String?>();
    await show(tester, answer: answer.future);
    await tester.enterText(counted(), '60');
    await tester.tap(closeButton());
    await tester.pump();

    // Act, Assert
    await expectClosesUnderQuestion(
      tester,
      dialog: find.byType(AlertDialog),
      answerSave: () => answer.complete(null),
    );
  });

  testWidgets('Cancelar in the same instant as Cerrar caja closes the dialog '
      'alone, not the page behind', (tester) async {
    // Arrange
    final answer = Completer<String?>();
    await show(tester, answer: answer.future);
    await tester.enterText(counted(), '60');

    // Act — no frame between the two.
    await tester.tap(closeButton());
    await tester.tap(find.text(CashStrings.cancel));
    await tester.pump();
    answer.complete(null);
    await tester.pumpAndSettle();

    // Assert
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('show'), findsOneWidget);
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
    expect(result(), (
      countedAmount: 5950,
      notes: 'Faltó medio sol',
      consolidatedBoleta: null,
    ));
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
    expect(result(), (countedAmount: 0, notes: null, consolidatedBoleta: null));
  });

  group('BR-43: the sales with no Boleta', () {
    const both = UndocumentedSales(
      threshold: 500,
      smallCount: 12,
      smallAmount: 3800,
      largeCount: 3,
      largeAmount: 12000,
    );
    const issued = 'Ya llené la boleta única por S/ 38.00';

    testWidgets('should say nothing when every sale has its own', (
      tester,
    ) async {
      await show(tester);
      expect(find.text(CashStrings.undocumentedTitle), findsNothing);
      expect(find.byType(CheckboxListTile), findsNothing);
    });

    testWidgets('should show both groups, and close without the Boleta', (
      tester,
    ) async {
      // Arrange
      final result = await show(tester, undocumented: both);
      expect(find.text('Hasta S/ 5.00 (12)'), findsOneWidget);
      expect(find.text('S/ 38.00'), findsOneWidget);
      expect(find.text('De más de S/ 5.00 (3)'), findsOneWidget);
      expect(find.text('S/ 120.00'), findsOneWidget);

      // Act
      await tester.enterText(counted(), '60');
      await tester.ensureVisible(closeButton());
      await tester.tap(closeButton());
      await tester.pumpAndSettle();

      // Assert
      expect(result()?.countedAmount, 6000);
      expect(result()?.consolidatedBoleta, isNull);
    });

    testWidgets('should take the consolidated Boleta on the suggested '
        'number, with no DNI to ask', (tester) async {
      // Arrange
      final result = await show(tester, undocumented: both);
      await tester.enterText(counted(), '60');

      // Act
      await tester.ensureVisible(find.text(issued));
      await tester.tap(find.text(issued));
      await tester.pumpAndSettle();
      expect(find.text('Boleta 001-000046'), findsOneWidget);
      expect(find.text(BoletaStrings.idNumberOptional), findsNothing);
      await tester.ensureVisible(closeButton());
      await tester.tap(closeButton());
      await tester.pumpAndSettle();

      // Assert
      expect(result()?.consolidatedBoleta, testBoleta);
    });

    testWidgets('should ask for the number she said she used (ADR-0039)', (
      tester,
    ) async {
      // Arrange
      final result = await show(tester, undocumented: both);
      await tester.enterText(counted(), '60');
      await tester.ensureVisible(find.text(issued));
      await tester.tap(find.text(issued));
      await tester.pumpAndSettle();

      // Act
      await tester.ensureVisible(find.text(BoletaStrings.change));
      await tester.tap(find.text(BoletaStrings.change));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, BoletaStrings.number),
        '',
      );
      await tester.ensureVisible(closeButton());
      await tester.tap(closeButton());
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(BoletaStrings.numberInvalid), findsOneWidget);
      expect(result(), isNull);
    });

    testWidgets('should have the consolidated Boleta in view without '
        'scrolling, on a window smaller than the store screen', (tester) async {
      // Arrange
      await show(tester, undocumented: both);
      tester.view.physicalSize = const Size(1265, 683);
      await tester.pumpAndSettle();
      await tester.enterText(counted(), '59');
      await tester.tap(closeButton());
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(issued).hitTestable(), findsOneWidget);

      // Act
      await tester.tap(find.text(issued));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(BoletaStrings.change).hitTestable(), findsOneWidget);
    });

    testWidgets('should stay open with her count when the close is '
        'refused, and say why (walkthrough, 2026-12-11)', (tester) async {
      // Arrange
      await show(tester, undocumented: both, refusal: 'No se pudo');
      await tester.enterText(counted(), '60');

      // Act
      await tester.tap(closeButton());
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('No se pudo'), findsOneWidget);
      expect(find.text('60'), findsOneWidget);
    });

    testWidgets('should offer no consolidated Boleta when only larger sales '
        'lack one', (tester) async {
      await show(
        tester,
        undocumented: both.copyWith(smallCount: 0, smallAmount: 0),
      );
      expect(find.text('De más de S/ 5.00 (3)'), findsOneWidget);
      expect(find.byType(CheckboxListTile), findsNothing);
    });
  });
}
