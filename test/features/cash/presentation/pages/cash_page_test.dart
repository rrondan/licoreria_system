import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/di/injection.dart';
import 'package:licoreria_system/core/utils/submission.dart';
import 'package:licoreria_system/features/cash/constants/cash_strings.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement_type.dart';
import 'package:licoreria_system/features/cash/presentation/bloc/cash_session_bloc.dart';
import 'package:licoreria_system/features/cash/presentation/pages/cash_page.dart';
import 'package:licoreria_system/features/cash/presentation/widgets/organisms/cash_status_chip.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/cash_fixtures.dart';
import '../../../../support/cash_mocks.dart';
import '../../../../support/widget_host.dart';

void main() {
  late MockCashSessionBloc bloc;

  setUpAll(
    () => registerFallbackValue(const CashSessionEvent.openingSubmitted(0)),
  );

  setUp(() => bloc = MockCashSessionBloc());

  Future<void> pumpPage(
    WidgetTester tester,
    CashSessionState state, {
    DateTime? now,
  }) async {
    when(() => bloc.state).thenReturn(state);
    whenListen(
      bloc,
      const Stream<CashSessionState>.empty(),
      initialState: state,
    );
    await pumpHosted(
      tester,
      BlocProvider<CashSessionBloc>.value(
        value: bloc,
        child: CashPageBody(now: () => now ?? DateTime(2026, 12, 10, 12)),
      ),
    );
  }

  final open = buildOpenSession(
    movements: [
      buildCashMovement(id: 'm1', type: CashMovementType.sale, amount: 2500),
      buildCashMovement(
        id: 'm2',
        type: CashMovementType.withdrawal,
        amount: -1000,
        reason: 'Pago al proveedor',
        userId: 'user-assistant',
      ),
    ],
    userNames: {'user-admin': 'Rosa', 'user-assistant': 'Luis'},
  );

  group('no session', () {
    testWidgets('should offer to open it', (tester) async {
      // Act
      await pumpPage(tester, const CashSessionState.ready(session: null));

      // Assert
      expect(find.text(CashStrings.sessionClosed), findsOneWidget);
      expect(find.text(CashStrings.openSession), findsOneWidget);
    });

    testWidgets('BR-74: should offer the latest close again', (tester) async {
      // Arrange
      await pumpPage(
        tester,
        const CashSessionState.ready(session: null, hasClosedSession: true),
      );

      // Act
      await tester.tap(find.text(CashStrings.reprintClose));

      // Assert
      verify(() => bloc.add(const CashSessionEvent.closeReprintRequested()))
          .called(1);
    });

    testWidgets('should not offer it before the first close', (tester) async {
      // Act
      await pumpPage(tester, const CashSessionState.ready(session: null));

      // Assert
      expect(find.text(CashStrings.reprintClose), findsNothing);
    });

    testWidgets('should not take a second press for a moment, and still open '
        'the session', (tester) async {
      // Act
      await pumpPage(
        tester,
        const CashSessionState.ready(
          session: null,
          hasClosedSession: true,
          isReprinting: true,
        ),
      );

      // Assert
      final button = tester.widget<OutlinedButton>(
        find.widgetWithText(OutlinedButton, CashStrings.reprintClose),
      );
      expect(button.onPressed, isNull);
      final open = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, CashStrings.openSession),
      );
      expect(open.onPressed, isNotNull);
    });

    testWidgets('should open it with the float she types', (tester) async {
      // Arrange
      await pumpPage(tester, const CashSessionState.ready(session: null));

      // Act
      await tester.tap(find.text(CashStrings.openSession));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '80');
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(FilledButton, CashStrings.openSession),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      verify(() => bloc.add(const CashSessionEvent.openingSubmitted(8000)))
          .called(1);
    });
  });

  group('open session', () {
    testWidgets('should show who opened it, the summary and the hand-typed '
        'movements with who did them', (tester) async {
      // Act
      await pumpPage(
        tester,
        CashSessionState.ready(session: open, hasClosedSession: true),
      );

      // Assert
      expect(find.text(CashStrings.sessionOpen), findsOneWidget);
      expect(find.text('Abierta a las 10:00 por Rosa'), findsOneWidget);
      // 50.00 + 25.00 − 10.00
      expect(find.text('S/ 65.00'), findsOneWidget);
      expect(find.text('Pago al proveedor · Luis'), findsOneWidget);
      // The latest close prints again only with no session open (BR-74).
      expect(find.text(CashStrings.reprintClose), findsNothing);
      // A sale is in the summary, not in the hand-typed list.
      expect(find.text(CashStrings.typeSale), findsNothing);
    });

    testWidgets('should record a withdrawal through its dialog', (
      tester,
    ) async {
      // Arrange
      await pumpPage(tester, CashSessionState.ready(session: open));

      // Act
      await tester.tap(
        find.widgetWithText(OutlinedButton, CashStrings.recordWithdrawal),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, CashStrings.amountLabel),
        '20',
      );
      await tester.enterText(
        find.widgetWithText(TextField, CashStrings.reasonLabel),
        'Hielo',
      );
      await tester.tap(find.widgetWithText(FilledButton, CashStrings.save));
      await tester.pumpAndSettle();

      // Assert
      verify(
        () => bloc.add(
          const CashSessionEvent.movementSubmitted(
            type: CashMovementType.withdrawal,
            amount: 2000,
            reason: 'Hielo',
            allowOverdraw: false,
          ),
        ),
      ).called(1);
    });

    testWidgets('should close with the count', (tester) async {
      // Arrange
      await pumpPage(tester, CashSessionState.ready(session: open));

      // Act
      await tester.tap(find.text(CashStrings.closeSession));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, CashStrings.countedLabel),
        '65',
      );
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(FilledButton, CashStrings.closeSession),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      verify(
        () => bloc.add(
          const CashSessionEvent.closingSubmitted(
            countedAmount: 6500,
            notes: null,
          ),
        ),
      ).called(1);
    });

    testWidgets('BR-24: a void is listed with its reason and who did it', (
      tester,
    ) async {
      // Act
      await pumpPage(
        tester,
        CashSessionState.ready(
          session: buildOpenSession(
            movements: [
              buildCashMovement(
                id: 'm1',
                type: CashMovementType.sale,
                amount: 3200,
              ),
              buildCashMovement(
                id: 'm2',
                type: CashMovementType.voidSale,
                amount: -3200,
                reason: 'Cobro duplicado',
                saleId: 'sale-1',
              ),
            ],
            receiptNumbers: const {'sale-1': 12},
          ),
        ),
      );

      // Assert
      expect(find.text('Anulación · Venta N° 12'), findsOneWidget);
      expect(find.text('Cobro duplicado · Rosa'), findsOneWidget);
      expect(find.text(CashStrings.typeSale), findsNothing);
    });

    testWidgets('BR-63: a paid external withdrawal is listed with its reason '
        'and who recorded it', (tester) async {
      // Act
      await pumpPage(
        tester,
        CashSessionState.ready(
          session: buildOpenSession(
            movements: [
              buildCashMovement(
                type: CashMovementType.externalWithdrawal,
                amount: 1250,
                reason: 'Para la fiesta del vecino',
              ),
            ],
          ),
        ),
      );

      // Assert
      expect(find.text('Salida externa'), findsOneWidget);
      expect(find.text('Para la fiesta del vecino · Rosa'), findsOneWidget);
      expect(find.text(CashStrings.noMovements), findsNothing);
    });

    testWidgets('should say there are no movements yet', (tester) async {
      // Act
      await pumpPage(
        tester,
        CashSessionState.ready(session: buildOpenSession()),
      );

      // Assert
      expect(find.text(CashStrings.noMovements), findsOneWidget);
      expect(find.text(CashStrings.movementsHelp), findsOneWidget);
      expect(find.text(CashStrings.seeSales), findsOneWidget);
    });
  });

  testWidgets('BR-76: an earlier-day session can only be closed', (
    tester,
  ) async {
    // Act
    await pumpPage(
      tester,
      CashSessionState.ready(session: open),
      now: DateTime(2026, 12, 11, 9),
    );

    // Assert
    expect(find.text(CashStrings.sessionFromEarlierDay), findsOneWidget);
    expect(find.text(CashStrings.earlierDayHelp), findsOneWidget);
    // The day first, as the receipt prints it.
    expect(find.textContaining('Abierta el 10/12/2026'), findsOneWidget);
    final withdrawal = tester.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, CashStrings.recordWithdrawal),
    );
    expect(withdrawal.onPressed, isNull);
    final close = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, CashStrings.closeSession),
    );
    expect(close.onPressed, isNotNull);
  });

  testWidgets('should show what went wrong', (tester) async {
    // Act
    await pumpPage(
      tester,
      const CashSessionState.ready(
        session: null,
        errorMessage: CashStrings.noOpenSession,
      ),
    );

    // Assert
    expect(find.text(CashStrings.noOpenSession), findsOneWidget);
  });

  testWidgets('should show a failed read', (tester) async {
    // Act
    await pumpPage(
      tester,
      const CashSessionState.failed(CashStrings.loadFailed),
    );

    // Assert
    expect(find.text(CashStrings.loadFailed), findsOneWidget);
  });

  testWidgets('should lock the buttons while saving', (tester) async {
    // Act
    await pumpPage(
      tester,
      CashSessionState.ready(session: open, isSaving: true),
    );

    // Assert
    final deposit = tester.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, CashStrings.recordDeposit),
    );
    expect(deposit.onPressed, isNull);
    expect(find.text(CashStrings.saving), findsOneWidget);
  });

  // The chip the router hands the catalog (ADR-0013). It builds its own BLoC
  // from the container and starts it (PR #6 review).
  group('CashStatusEntry', () {
    setUp(() {
      when(() => bloc.state).thenReturn(const CashSessionState.loading());
      whenListen(
        bloc,
        const Stream<CashSessionState>.empty(),
        initialState: const CashSessionState.loading(),
      );
      getIt.registerFactory<CashSessionBloc>(() => bloc);
    });

    tearDown(() => getIt.unregister<CashSessionBloc>());

    testWidgets('should start its own BLoC and show the chip', (tester) async {
      // Act
      await pumpHosted(tester, const CashStatusEntry());

      // Assert
      verify(() => bloc.add(const CashSessionEvent.opened())).called(1);
      expect(find.byType(CashStatusChip), findsOneWidget);
    });

    testWidgets('BR-75: should tell the chip not to offer to open a session '
        'right after the setup', (tester) async {
      // Act
      await pumpHosted(tester, const CashStatusEntry(offersToOpen: false));

      // Assert
      final chip = tester.widget<CashStatusChip>(find.byType(CashStatusChip));
      expect(chip.offersToOpen, isFalse);
    });
  });

  testWidgets('a refused close says why in the dialog, with her count still '
      'there, and not on the screen behind (walkthrough, 2026-12-11)', (
    tester,
  ) async {
    // Arrange
    final ready = CashSessionState.ready(session: open) as CashSessionReady;
    final states = StreamController<CashSessionState>.broadcast();
    addTearDown(states.close);
    await pumpPage(tester, ready);
    when(() => bloc.stream).thenAnswer((_) => states.stream);
    await tester.tap(find.text(CashStrings.closeSession));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, CashStrings.countedLabel),
      '65',
    );

    // Act
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, CashStrings.closeSession),
      ),
    );
    states
      ..add(ready.copyWith(isSaving: true))
      ..add(ready.copyWith(errorMessage: 'Repetida'));
    await tester.pumpAndSettle();

    // Assert
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Repetida'),
      ),
      findsOneWidget,
    );
    expect(find.text('65'), findsOneWidget);
    verify(() => bloc.add(const CashSessionEvent.messageDismissed())).called(1);
  });

  testWidgets('a close the screen did not take says so in the dialog, instead '
      'of closing as if it was recorded', (tester) async {
    // Arrange — the bloc never goes busy.
    final states = StreamController<CashSessionState>.broadcast();
    addTearDown(states.close);
    await pumpPage(tester, CashSessionState.ready(session: open));
    when(() => bloc.stream).thenAnswer((_) => states.stream);
    await tester.tap(find.text(CashStrings.closeSession));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, CashStrings.countedLabel),
      '65',
    );

    // Act
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, CashStrings.closeSession),
      ),
    );
    await tester.pump(Submission.startWindow);
    await tester.pumpAndSettle();

    // Assert
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text(AppStrings.notAnswered),
      ),
      findsOneWidget,
    );
    expect(find.text('65'), findsOneWidget);
  });

  testWidgets('what it announced goes away on leaving the tab', (tester) async {
    // Arrange
    await pumpPage(tester, const CashSessionState.ready(session: null));
    verifyNever(() => bloc.add(const CashSessionEvent.messageDismissed()));

    // Act
    await setTabShown(tester, shown: false);

    // Assert
    verify(() => bloc.add(const CashSessionEvent.messageDismissed())).called(1);
  });
}
