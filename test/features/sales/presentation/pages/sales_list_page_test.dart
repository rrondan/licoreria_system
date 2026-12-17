import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/cash/selling_status.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/constants/boleta_strings.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/core/printing/receipt_printing.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/core/utils/submission.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_status.dart';
import 'package:licoreria_system/features/sales/domain/entities/session_sales.dart';
import 'package:licoreria_system/features/sales/domain/usecases/save_boleta_usecase.dart';
import 'package:licoreria_system/features/sales/domain/usecases/void_sale_usecase.dart';
import 'package:licoreria_system/features/sales/presentation/bloc/sales_list_bloc.dart';
import 'package:licoreria_system/features/sales/presentation/pages/sales_list_page.dart';
import 'package:licoreria_system/features/sales/presentation/widgets/widgets.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/boleta_fixtures.dart';
import '../../../../support/printing_mocks.dart';
import '../../../../support/sales_fixtures.dart';
import '../../../../support/sales_mocks.dart';
import '../../../../support/user_fixtures.dart';
import '../../../../support/widget_host.dart';

/// The Ventas tab — F7. A real [SalesListBloc] over a mocked repository and
/// use case, so each tap goes all the way to the state.
void main() {
  late MockSalesRepository repository;
  late MockVoidSaleUseCase voidSale;
  late MockSaveBoletaUseCase saveBoleta;
  late MockReceiptPrinting printing;
  late SalesListBloc bloc;

  final mixed = buildSale(
    id: 'sale-2',
    receiptNumber: 2,
    total: 6400,
    userId: 'user-assistant',
    userName: 'Luis',
    lines: const [rumLine, rumLine],
    payments: const [
      SalePayment(method: PaymentMethod.cash, amount: 4000),
      SalePayment(method: PaymentMethod.yape, amount: 2400),
    ],
  );
  final voided = buildSale(
    status: SaleStatus.voided,
    voidReason: 'Cobro duplicado',
    voidedByName: 'Rosa',
  );

  setUpAll(
    () => registerFallbackValue(
      const VoidSaleParams(saleId: '', reason: '', allowOverdraw: false),
    ),
  );

  setUp(() {
    repository = MockSalesRepository();
    voidSale = MockVoidSaleUseCase();
    saveBoleta = MockSaveBoletaUseCase();
    printing = MockReceiptPrinting();
    when(() => voidSale(any())).thenAnswer((_) async => const Success(null));
  });

  Future<void> pumpPage(
    WidgetTester tester, {
    SessionSales? sessionSales,
    bool noSession = false,
    CurrentUser? user,
  }) async {
    when(repository.watchSessionSales).thenAnswer(
      (_) => Stream.value(
        noSession
            ? null
            : sessionSales ??
                  SessionSales(sales: [mixed, voided], expectedCash: 9000),
      ),
    );
    when(repository.watchSellingStatus)
        .thenAnswer((_) => Stream.value(const SellingStatus.open()));
    bloc = SalesListBloc(
      repository,
      voidSale,
      saveBoleta,
      user ?? signedInAdmin(),
      printing,
    )..add(const SalesListEvent.started());
    addTearDown(bloc.close);
    await pumpHosted(
      tester,
      BlocProvider.value(value: bloc, child: const SalesListPageBody()),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('F7: lists the session\'s sales, revenue without the voided '
      '(BR-102), and shows the newest', (tester) async {
    // Arrange / Act
    await pumpPage(tester);

    // Assert
    expect(find.text('1 venta · S/ 64.00 · 1 anulada'), findsOneWidget);
    expect(find.text('N° 2'), findsOneWidget);
    expect(find.text('N° 1'), findsOneWidget);
    expect(find.text('Venta N° 2'), findsOneWidget);
    expect(find.text(SalesStrings.voidAction), findsOneWidget);
  });

  testWidgets('ADR-0027: "Reimprimir ticket" queues the sale shown, and says '
      'so', (tester) async {
    // Arrange
    when(() => printing.reprintSale(any()))
        .thenAnswer((_) async => const Success(null));
    await pumpPage(tester);

    VoidCallback? onPressed() => tester
        .widget<OutlinedButton>(
          find.widgetWithText(OutlinedButton, SalesStrings.reprintAction),
        )
        .onPressed;

    // Act — a double click, the first press already queued.
    await tester.tap(find.text(SalesStrings.reprintAction));
    await tester.pumpAndSettle();
    expect(onPressed(), isNull);
    await tester.tap(find.text(SalesStrings.reprintAction));
    await tester.pumpAndSettle();

    // Assert
    verify(() => printing.reprintSale('sale-2')).called(1);
    expect(find.text('Ticket N° 2 enviado a imprimir.'), findsOneWidget);

    // Act — and once the pause is over she can ask for another copy.
    await tester.pump(ReceiptPrinting.reprintPause);
    await tester.pumpAndSettle();

    // Assert
    expect(onPressed(), isNotNull);
  });

  testWidgets('a voided sale says when, who and why (INV-13), and offers no '
      'void', (tester) async {
    // Arrange
    await pumpPage(tester);

    // Act
    await tester.tap(find.text('N° 1'));
    await tester.pumpAndSettle();

    // Assert
    expect(find.text('Venta N° 1'), findsOneWidget);
    expect(find.text('Anulada a las 10:00 por Rosa'), findsOneWidget);
    expect(find.text('Motivo: Cobro duplicado'), findsOneWidget);
    expect(find.text(SalesStrings.voidAction), findsNothing);
  });

  testWidgets('F7 step 1: typing the number finds the sale', (tester) async {
    // Arrange
    await pumpPage(tester);

    // Act
    await tester.enterText(find.byType(TextField), '9');
    await tester.pumpAndSettle();

    // Assert
    expect(find.text('Ninguna venta tiene el N° 9.'), findsOneWidget);
    expect(find.text(SalesStrings.pickSale), findsOneWidget);
  });

  testWidgets('↓ moves to the next sale', (tester) async {
    // Arrange
    await pumpPage(tester);

    // Act
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();

    // Assert
    expect(find.text('Venta N° 1'), findsOneWidget);
  });

  testWidgets('the list follows the arrows', (tester) async {
    // Arrange
    await pumpPage(
      tester,
      sessionSales: SessionSales(
        sales: [
          for (var i = 40; i > 0; i--)
            buildSale(id: 'sale-$i', receiptNumber: i),
        ],
        expectedCash: 5000,
      ),
    );
    final picked = find.byWidgetPredicate(
      (w) => w is SaleListRow && w.isSelected,
    );

    // Act / Assert — past the bottom edge, then back past the top one.
    for (final (key, numbers) in [
      (LogicalKeyboardKey.arrowDown, [for (var i = 39; i > 0; i--) i]),
      (LogicalKeyboardKey.arrowUp, [for (var i = 2; i <= 40; i++) i]),
    ]) {
      for (final number in numbers) {
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
        expect(tester.widget<SaleListRow>(picked).sale.receiptNumber, number);
        expect(isInSight(tester, picked), isTrue, reason: 'sale $number');
      }
    }
  });

  testWidgets('BR-110: the assistant sees a sale of someone else\'s and is '
      'told why she cannot void it', (tester) async {
    // Arrange
    await pumpPage(
      tester,
      user: signedInAssistant(),
      sessionSales: SessionSales(sales: [buildSale()], expectedCash: 8200),
    );

    // Assert
    expect(find.text('Venta N° 1'), findsOneWidget);
    expect(find.text(SalesStrings.cannotVoidOthers), findsOneWidget);
    expect(find.text(SalesStrings.voidAction), findsNothing);
  });

  testWidgets('with no session open it says so', (tester) async {
    await pumpPage(tester, noSession: true);
    expect(find.text(SalesStrings.listNoSessionTitle), findsOneWidget);
  });

  testWidgets('F7 steps 3 and 4: the dialog says what to give back by each '
      'way paid, asks for a reason, then voids', (tester) async {
    // Arrange
    await pumpPage(tester);
    await tester.tap(find.text(SalesStrings.voidAction));
    await tester.pumpAndSettle();

    // Assert: what to give back.
    expect(find.text('Anular venta N° 2'), findsOneWidget);
    expect(find.text('S/ 40.00 en efectivo, de la caja'), findsOneWidget);
    expect(find.text('S/ 24.00 por Yape, fuera del sistema'), findsOneWidget);

    // Act: no reason.
    await tester.tap(find.widgetWithText(FilledButton, 'Anular venta'));
    await tester.pumpAndSettle();

    // Assert
    expect(find.text(SalesStrings.voidReasonRequired), findsOneWidget);
    verifyNever(() => voidSale(any()));

    // Act: with a reason.
    await tester.enterText(
      find.widgetWithText(TextFormField, SalesStrings.voidReasonLabel),
      'Se arrepintió',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Anular venta'));
    await tester.pumpAndSettle();

    // Assert
    verify(
      () => voidSale(
        const VoidSaleParams(
          saleId: 'sale-2',
          reason: 'Se arrepintió',
          allowOverdraw: false,
        ),
      ),
    ).called(1);
    expect(find.text('Venta N° 2 anulada.'), findsOneWidget);

    // Act: on leaving the tab, it has been read.
    await setTabShown(tester, shown: false);
    await setTabShown(tester, shown: true);

    // Assert
    expect(find.text('Venta N° 2 anulada.'), findsNothing);
  });

  testWidgets('BR-77: a cash refund over the expected cash is confirmed '
      'first', (tester) async {
    // Arrange: S/ 40.00 of cash to give back, S/ 30.00 expected.
    await pumpPage(
      tester,
      sessionSales: SessionSales(sales: [mixed], expectedCash: 3000),
    );
    await tester.tap(find.text(SalesStrings.voidAction));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, SalesStrings.voidReasonLabel),
      'Se arrepintió',
    );

    // Act
    await tester.tap(find.widgetWithText(FilledButton, 'Anular venta'));
    await tester.pumpAndSettle();

    // Assert
    expect(
      find.text(
        'Según el sistema hay S/ 30.00 en caja. ¿Devolver S/ 40.00 igual? '
        'La diferencia saldrá en el arqueo.',
      ),
      findsOneWidget,
    );
    verifyNever(() => voidSale(any()));

    // Act
    await tester.tap(find.text(SalesStrings.voidOverdrawConfirm));
    await tester.pumpAndSettle();

    // Assert
    verify(
      () => voidSale(
        const VoidSaleParams(
          saleId: 'sale-2',
          reason: 'Se arrepintió',
          allowOverdraw: true,
        ),
      ),
    ).called(1);
  });

  testWidgets('PR #11 review, 5: refused for BR-77 at submit, the dialog '
      'opens again with her reason and the warning, and she confirms', (
    tester,
  ) async {
    // Arrange: the screen thought S/ 90.00 was in the drawer, so the dialog
    // did not warn; the transaction found less.
    when(() => voidSale(any())).thenAnswer(
      (invocation) async =>
          (invocation.positionalArguments.single as VoidSaleParams)
              .allowOverdraw
          ? const Success(null)
          : const Error(
              AppError.business(
                message: 'Hay menos efectivo',
                code: 'BR-77',
                context: 'test',
              ),
            ),
    );
    await pumpPage(tester);
    await tester.tap(find.text(SalesStrings.voidAction));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, SalesStrings.voidReasonLabel),
      'Se arrepintió',
    );

    // Act
    await tester.tap(find.widgetWithText(FilledButton, 'Anular venta'));
    await tester.pumpAndSettle();

    // Assert: open again, her reason in it, one press from confirming.
    expect(find.text('Se arrepintió'), findsOneWidget);
    expect(find.text(SalesStrings.voidOverdrawConfirm), findsOneWidget);
    expect(find.text('Hay menos efectivo'), findsNothing);

    // Act
    await tester.tap(find.text(SalesStrings.voidOverdrawConfirm));
    await tester.pumpAndSettle();

    // Assert
    verify(
      () => voidSale(
        const VoidSaleParams(
          saleId: 'sale-2',
          reason: 'Se arrepintió',
          allowOverdraw: true,
        ),
      ),
    ).called(1);
    expect(find.text('Venta N° 2 anulada.'), findsOneWidget);
  });

  testWidgets('a sale voided at the counter shows at once (ADR-0022)', (
    tester,
  ) async {
    // Arrange
    final stream = StreamController<SessionSales?>();
    addTearDown(stream.close);
    when(repository.watchSessionSales).thenAnswer((_) => stream.stream);
    when(repository.watchSellingStatus)
        .thenAnswer((_) => Stream.value(const SellingStatus.open()));
    bloc = SalesListBloc(
      repository,
      voidSale,
      saveBoleta,
      signedInAdmin(),
      printing,
    )..add(const SalesListEvent.started());
    addTearDown(bloc.close);
    await pumpHosted(
      tester,
      BlocProvider.value(value: bloc, child: const SalesListPageBody()),
    );
    stream.add(SessionSales(sales: [mixed], expectedCash: 9000));
    await tester.pumpAndSettle();

    // Act
    stream.add(
      SessionSales(
        sales: [
          mixed.copyWith(
            status: SaleStatus.voided,
            voidReason: 'Error',
            voidedAt: mixed.occurredAt,
            voidedByName: 'Rosa',
          ),
        ],
        expectedCash: 5000,
      ),
    );
    await tester.pumpAndSettle();

    // Assert
    expect(find.text(SalesStrings.voidedChip), findsNWidgets(2));
    expect(find.text('0 ventas · S/ 0.00 · 1 anulada'), findsOneWidget);
  });

  testWidgets('fits the store\'s 1366×768 screen with forty sales', (
    tester,
  ) async {
    await pumpPage(
      tester,
      sessionSales: SessionSales(
        sales: [
          for (var i = 40; i > 0; i--)
            buildSale(id: 'sale-$i', receiptNumber: i),
        ],
        expectedCash: 5000,
      ),
    );
    expect(tester.takeException(), isNull);
  });

  group('Boleta — BR-41', () {
    setUp(() {
      registerFallbackValue(const SaveBoletaParams(saleId: '', boleta: null));
      when(repository.watchBoletaBook)
          .thenAnswer((_) => Stream.value(testBoletaBook));
      when(() => saveBoleta(any()))
          .thenAnswer((_) async => const Success(null));
    });

    SaveBoletaParams sent() =>
        verify(() => saveBoleta(captureAny())).captured.single
            as SaveBoletaParams;

    testWidgets('records one on a sale already made, on the suggested '
        'number', (tester) async {
      // Arrange
      await pumpPage(tester);

      // Act
      await tester.tap(find.text(SalesStrings.boletaRecord));
      await tester.pumpAndSettle();
      expect(find.text('Boleta de la venta N° 2'), findsOneWidget);
      expect(find.text(SalesStrings.boletaRemove), findsNothing);
      await tester.tap(find.text(SalesStrings.boletaSave));
      await tester.pumpAndSettle();

      // Assert
      expect(
        sent(),
        const SaveBoletaParams(saleId: 'sale-2', boleta: testBoleta),
      );
      expect(
        find.text('Boleta 001-000046 anotada en la venta N° 2.'),
        findsOneWidget,
      );
    });

    testWidgets('shows the one it has, to correct it or take it off', (
      tester,
    ) async {
      // Arrange
      await pumpPage(
        tester,
        sessionSales: SessionSales(
          sales: [
            mixed.copyWith(
              boleta: testBoleta.copyWith(customerIdNumber: '01234567'),
            ),
          ],
          expectedCash: 9000,
        ),
      );
      expect(find.text('Boleta 001-000046 · DNI 01234567'), findsOneWidget);

      // Act
      await tester.tap(find.text(SalesStrings.boletaCorrect));
      await tester.pumpAndSettle();
      await tester.tap(find.text(SalesStrings.boletaRemove));
      await tester.pumpAndSettle();

      // Assert — BR-41: it asks first.
      expect(
        find.text('¿Quitar la boleta 001-000046 de la venta N° 2?'),
        findsOneWidget,
      );
      verifyNever(() => saveBoleta(any()));

      // Act
      await tester.tap(find.text(SalesStrings.boletaRemoveConfirm));
      await tester.pumpAndSettle();

      // Assert
      expect(sent(), const SaveBoletaParams(saleId: 'sale-2', boleta: null));
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('BR-41: a second Enter on "Quitar boleta" does not take it '
        'off, and goes back to the Boleta', (tester) async {
      // Arrange
      await pumpPage(
        tester,
        sessionSales: SessionSales(
          sales: [mixed.copyWith(boleta: testBoleta)],
          expectedCash: 9000,
        ),
      );
      await tester.tap(find.text(SalesStrings.boletaCorrect));
      await tester.pumpAndSettle();
      await tester.tap(find.text(SalesStrings.boletaRemove));
      await tester.pumpAndSettle();

      // Act
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      // Assert
      verifyNever(() => saveBoleta(any()));
      expect(find.text('Boleta de la venta N° 2'), findsOneWidget);
      expect(find.text(SalesStrings.boletaRemoveConfirm), findsNothing);
    });

    testWidgets('BR-41: two presses before the next frame ask only once', (
      tester,
    ) async {
      // Arrange
      await pumpPage(
        tester,
        sessionSales: SessionSales(
          sales: [mixed.copyWith(boleta: testBoleta)],
          expectedCash: 9000,
        ),
      );
      await tester.tap(find.text(SalesStrings.boletaCorrect));
      await tester.pumpAndSettle();

      Focus.of(tester.element(find.text(SalesStrings.boletaRemove)))
          .requestFocus();
      await tester.pump();

      // Act — no frame between the two: the question is not built yet, and
      // the button still has the keyboard. A second click would be absorbed.
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      // Assert: with two, the dialog behind stayed stuck after confirming.
      expect(find.text(SalesStrings.boletaRemoveConfirm), findsOneWidget);
      verifyNever(() => saveBoleta(any()));
    });

    testWidgets('going back while it saves keeps the dialog until the answer, '
        'and never closes the page behind', (tester) async {
      // Arrange
      final answer = Completer<Result<void, AppError>>();
      when(() => saveBoleta(any())).thenAnswer((_) => answer.future);
      await pumpPage(tester);
      await tester.tap(find.text(SalesStrings.boletaRecord));
      await tester.pumpAndSettle();
      await tester.tap(find.text(SalesStrings.boletaSave));
      await tester.pump();

      // Act
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.tap(find.text(SalesStrings.cancel));
      await tester.pump();

      // Assert
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);

      // Act
      answer.complete(const Success(null));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(SalesListPageBody), findsOneWidget);
    });

    testWidgets('a question opened over it while it saves stays, and the '
        'dialog closes itself', (tester) async {
      // Arrange
      final answer = Completer<Result<void, AppError>>();
      when(() => saveBoleta(any())).thenAnswer((_) => answer.future);
      await pumpPage(tester);
      await tester.tap(find.text(SalesStrings.boletaRecord));
      await tester.pumpAndSettle();
      await tester.tap(find.text(SalesStrings.boletaSave));
      await tester.pump();

      // Act, Assert
      await expectClosesUnderQuestion(
        tester,
        dialog: find.byType(AlertDialog),
        answerSave: () => answer.complete(const Success(null)),
      );
    });

    testWidgets('Cancelar in the same instant as Guardar closes the dialog '
        'alone, not the page behind', (tester) async {
      // Arrange
      final answer = Completer<Result<void, AppError>>();
      when(() => saveBoleta(any())).thenAnswer((_) => answer.future);
      await pumpPage(tester);
      await tester.tap(find.text(SalesStrings.boletaRecord));
      await tester.pumpAndSettle();

      // Act — no frame between the two.
      await tester.tap(find.text(SalesStrings.boletaSave));
      await tester.tap(find.text(SalesStrings.cancel));
      await tester.pump();
      answer.complete(const Success(null));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(SalesListPageBody), findsOneWidget);
    });

    testWidgets('a Boleta the screen did not take says so in the dialog, '
        'instead of closing as if it was recorded', (tester) async {
      // Arrange — another save is under way, so the event is dropped.
      final first = Completer<Result<void, AppError>>();
      when(() => saveBoleta(any())).thenAnswer((_) => first.future);
      await pumpPage(tester);
      await tester.tap(find.text(SalesStrings.boletaRecord));
      await tester.pumpAndSettle();
      bloc.add(SalesListEvent.boletaSubmitted(sale: mixed, boleta: testBoleta));
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.text(SalesStrings.boletaSave));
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
      first.complete(const Success(null));
      await tester.pumpAndSettle();
    });

    testWidgets('a refused Boleta says why in the dialog, with what she typed '
        'still there', (tester) async {
      // Arrange
      when(() => saveBoleta(any())).thenAnswer(
        (_) async => const Error(
          AppError.business(message: 'Repetida', code: 'BR-41', context: null),
        ),
      );
      await pumpPage(tester);
      await tester.tap(find.text(SalesStrings.boletaRecord));
      await tester.pumpAndSettle();
      await tester.tap(find.text(BoletaStrings.changeWithId));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, BoletaStrings.number),
        '12',
      );

      // Act
      await tester.tap(find.text(SalesStrings.boletaSave));
      await tester.pumpAndSettle();

      // Assert — only in the dialog.
      expect(find.text('Repetida'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Repetida'),
        ),
        findsOneWidget,
      );
      expect(find.text('12'), findsOneWidget);
    });

    testWidgets('Enter saves from a field, and on a button presses that button '
        '(found walking the app, 2026-12-11)', (tester) async {
      // Arrange
      await pumpPage(
        tester,
        sessionSales: SessionSales(
          sales: [mixed.copyWith(boleta: testBoleta)],
          expectedCash: 9000,
        ),
      );
      Future<void> open() async {
        await tester.tap(find.text(SalesStrings.boletaCorrect));
        await tester.pumpAndSettle();
      }

      Future<void> pressOn(String button) async {
        Focus.of(tester.element(find.text(button))).requestFocus();
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
      }

      // Act / Assert — cancelling sends nothing.
      await open();
      await pressOn(SalesStrings.cancel);
      expect(find.byType(AlertDialog), findsNothing);
      verifyNever(() => saveBoleta(any()));

      await open();
      await pressOn(SalesStrings.boletaRemove);
      await pressOn(SalesStrings.boletaRemoveConfirm);
      expect(sent().boleta, isNull);

      await open();
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(sent().boleta, testBoleta);
    });

    testWidgets('a voided sale takes none', (tester) async {
      // Arrange
      await pumpPage(tester);

      // Act
      await tester.tap(find.text('N° 1'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(SalesStrings.boletaRecord), findsNothing);
    });
  });
}
