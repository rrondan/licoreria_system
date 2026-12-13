import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:licoreria_system/core/design_system/theme/app_theme.dart';
import 'package:licoreria_system/features/cash/constants/cash_strings.dart';
import 'package:licoreria_system/features/cash/presentation/bloc/cash_session_bloc.dart';
import 'package:licoreria_system/features/cash/presentation/widgets/organisms/cash_status_chip.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../support/cash_fixtures.dart';
import '../../../../../support/cash_mocks.dart';
import '../../../../../support/widget_host.dart';

const _cashScreen = 'the cash screen';

void main() {
  late MockCashSessionBloc bloc;

  setUpAll(
    () => registerFallbackValue(const CashSessionEvent.openingSubmitted(0)),
  );

  setUp(() => bloc = MockCashSessionBloc());

  /// The chip in an app bar, under a router that has the cash screen.
  Future<void> pumpChip(
    WidgetTester tester, {
    required List<CashSessionState> states,
    DateTime? now,
    bool offersToOpen = true,
  }) async {
    whenListen(
      bloc,
      Stream.fromIterable(states),
      initialState: const CashSessionState.loading(),
    );
    tester.view
      ..physicalSize = storeScreen
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Scaffold(
            appBar: AppBar(
              actions: [
                BlocProvider<CashSessionBloc>.value(
                  value: bloc,
                  child: CashStatusChip(
                    offersToOpen: offersToOpen,
                    now: () => now ?? DateTime(2026, 12, 10, 12),
                  ),
                ),
              ],
            ),
          ),
          routes: [
            GoRoute(
              path: 'cash',
              builder: (context, state) =>
                  const Scaffold(body: Text(_cashScreen)),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
    );
    await tester.pumpAndSettle();
  }

  group('BR-75 — no session after sign-in', () {
    testWidgets('should offer to open it, once', (tester) async {
      // Arrange
      await pumpChip(
        tester,
        states: [const CashSessionState.ready(session: null)],
      );

      // Assert
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text(CashStrings.notNow), findsOneWidget);
    });

    testWidgets('should open it with the float she types', (tester) async {
      // Arrange
      await pumpChip(
        tester,
        states: [const CashSessionState.ready(session: null)],
      );

      // Act
      await tester.enterText(find.byType(TextField), '50');
      await tester.tap(
        find.widgetWithText(FilledButton, CashStrings.openSession),
      );
      await tester.pumpAndSettle();

      // Assert
      verify(() => bloc.add(const CashSessionEvent.openingSubmitted(5000)))
          .called(1);
    });

    testWidgets('"Ahora no" leaves the catalog usable and does not ask '
        'again', (tester) async {
      // Arrange
      await pumpChip(
        tester,
        states: [
          const CashSessionState.ready(session: null),
          const CashSessionState.ready(session: null, isSaving: true),
          const CashSessionState.ready(session: null),
        ],
      );

      // Act
      await tester.tap(find.text(CashStrings.notNow));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(CashStrings.openTitle), findsNothing);
      expect(find.text(CashStrings.barNoSession), findsOneWidget);
      verifyNever(() => bloc.add(any()));
    });
  });

  group('BR-75 — right after the first-run setup', () {
    testWidgets('should not offer to open a session', (tester) async {
      // Act
      await pumpChip(
        tester,
        offersToOpen: false,
        states: [const CashSessionState.ready(session: null)],
      );

      // Assert
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text(CashStrings.barNoSession), findsOneWidget);
    });

    testWidgets('BR-76: should still lead to close one left open by the '
        'assistant', (tester) async {
      // Act
      await pumpChip(
        tester,
        offersToOpen: false,
        states: [
          CashSessionState.ready(
            session: buildOpenSession(
              session: buildCashSession(
                openedAt: DateTime(2026, 12, 9, 18).millisecondsSinceEpoch,
              ),
            ),
          ),
        ],
      );

      // Assert
      expect(find.text(CashStrings.goToClose), findsOneWidget);
    });
  });

  testWidgets('should not ask when the session of today is open', (
    tester,
  ) async {
    // Act
    await pumpChip(
      tester,
      states: [CashSessionState.ready(session: buildOpenSession())],
    );

    // Assert
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text(CashStrings.barSessionToday), findsOneWidget);
  });

  group('BR-76 — a session left open from an earlier day', () {
    final stale = buildOpenSession(
      session: buildCashSession(
        openedAt: DateTime(2026, 12, 9, 18).millisecondsSinceEpoch,
      ),
    );

    testWidgets('should lead her to close it', (tester) async {
      // Arrange
      await pumpChip(tester, states: [CashSessionState.ready(session: stale)]);

      // Act
      await tester.tap(find.text(CashStrings.goToClose));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(_cashScreen), findsOneWidget);
    });

    testWidgets('should say so on the chip when she declines', (tester) async {
      // Arrange
      await pumpChip(tester, states: [CashSessionState.ready(session: stale)]);

      // Act
      await tester.tap(find.text(CashStrings.notNow));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(CashStrings.barYesterday), findsOneWidget);
      expect(find.text(_cashScreen), findsNothing);
    });
  });

  testWidgets('should show the outcome of opening from the question', (
    tester,
  ) async {
    // Arrange
    await pumpChip(
      tester,
      states: [
        const CashSessionState.ready(session: null),
        const CashSessionState.ready(session: null, isSaving: true),
        const CashSessionState.ready(
          session: null,
          errorMessage: CashStrings.sessionAlreadyOpen,
        ),
      ],
    );

    // Assert — the open question is on top; the message waits behind it.
    await tester.tap(find.text(CashStrings.notNow));
    await tester.pumpAndSettle();
    expect(find.text(CashStrings.sessionAlreadyOpen), findsOneWidget);
  });

  testWidgets('BR-76: an older session names its day rather than "ayer"', (
    tester,
  ) async {
    // Arrange
    final older = buildOpenSession(
      session: buildCashSession(
        openedAt: DateTime(2026, 12, 7, 18).millisecondsSinceEpoch,
      ),
    );
    await pumpChip(tester, states: [CashSessionState.ready(session: older)]);

    // Act
    await tester.tap(find.text(CashStrings.notNow));
    await tester.pumpAndSettle();

    // Assert
    expect(find.text('Caja del 7 dic.'), findsOneWidget);
    expect(find.text(CashStrings.barYesterday), findsNothing);
  });

  testWidgets('a tap opens the cash screen', (tester) async {
    // Arrange
    await pumpChip(
      tester,
      states: [CashSessionState.ready(session: buildOpenSession())],
    );

    // Act
    await tester.tap(find.text(CashStrings.barSessionToday));
    await tester.pumpAndSettle();

    // Assert
    expect(find.text(_cashScreen), findsOneWidget);
  });
}
