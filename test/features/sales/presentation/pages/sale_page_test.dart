import 'dart:async';
import 'dart:ui' show AppExitResponse;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/cash/selling_status.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/constants/boleta_strings.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/license/license_status.dart';
import 'package:licoreria_system/core/license/licensing.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/core/tab/tab_customer.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/core/utils/submission.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart.dart';
import 'package:licoreria_system/features/sales/domain/entities/recorded_sale.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';
import 'package:licoreria_system/features/sales/domain/entities/sellable_packaging.dart';
import 'package:licoreria_system/features/sales/domain/usecases/record_sale_usecase.dart';
import 'package:licoreria_system/features/sales/presentation/bloc/sale_bloc.dart';
import 'package:licoreria_system/features/sales/presentation/pages/sale_page.dart';
import 'package:licoreria_system/features/sales/presentation/widgets/widgets.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/boleta_fixtures.dart';
import '../../../../support/license_mocks.dart';
import '../../../../support/sales_fixtures.dart';
import '../../../../support/sales_mocks.dart';
import '../../../../support/widget_host.dart';

/// The counter by keyboard alone — F1 to F3. A real [SaleBloc] over a mocked
/// repository and use case, so each key goes all the way to the state.
void main() {
  late MockSalesRepository repository;
  late MockRecordSaleUseCase recordSale;
  late SaleBloc bloc;
  late FakeLicensing licensing;

  const recorded = RecordedSale(
    id: 'sale-1',
    receiptNumber: 12,
    total: 3200,
    occurredAt: 1,
  );

  setUpAll(
    () => registerFallbackValue(
      const RecordSaleParams(change: 0, cart: Cart(), payments: []),
    ),
  );

  setUp(() {
    repository = MockSalesRepository();
    recordSale = MockRecordSaleUseCase();
    licensing = FakeLicensing();
    when(() => recordSale(any()))
        .thenAnswer((_) async => const Success(recorded));
  });

  Future<void> pumpPage(
    WidgetTester tester, {
    SellingStatus status = const SellingStatus.open(),
    int rumStock = 12,
    Licensing? license,
    Stream<List<SellablePackaging>>? catalog,
  }) async {
    when(repository.watchSellablePackagings).thenAnswer(
      (_) =>
          catalog ??
          Stream.value([
            pilsenBottle(),
            pilsenCrate(),
            rum(currentStock: rumStock),
          ]),
    );
    when(repository.watchSellingStatus).thenAnswer((_) => Stream.value(status));
    bloc = SaleBloc(repository, recordSale, license ?? licensing)
      ..add(const SaleEvent.started());
    addTearDown(bloc.close);
    await pumpHosted(
      tester,
      BlocProvider.value(value: bloc, child: const SalePageBody()),
    );
    await tester.pumpAndSettle();
  }

  Future<void> scan(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
  }

  Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await tester.pumpAndSettle();
  }

  SaleReady state() => bloc.state as SaleReady;

  testWidgets('F1: a scan adds the product and shows the total', (
    tester,
  ) async {
    // Arrange
    await pumpPage(tester);

    // Act
    await scan(tester, '7751234000011');

    // Assert
    expect(find.text('Ron Cartavio 750ml'), findsOneWidget);
    expect(state().cart.total, 3200);
    expect(find.text(SalesStrings.emptyCartTitle), findsNothing);
  });

  testWidgets('F1 step 5: 6* before the code sells 6', (tester) async {
    // Arrange
    await pumpPage(tester);

    // Act
    await scan(tester, '6*7751234000011');

    // Assert
    expect(state().cart.lines.single.quantity, 6);
  });

  testWidgets('BR-08: a name filters as she types; Enter adds the highlighted '
      'packaging, ↓ moves to the next', (tester) async {
    // Arrange
    await pumpPage(tester);

    // Act
    await tester.enterText(find.byType(TextField), 'pilsen');
    await tester.pumpAndSettle();
    await press(tester, LogicalKeyboardKey.arrowDown);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    // Assert
    expect(
      state().cart.lines.single.packaging.packagingId,
      'pack-pilsen-crate',
    );
    expect(find.byType(TextField), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '',
    );
  });

  testWidgets('+ and − change the selected line; Supr removes it', (
    tester,
  ) async {
    // Arrange
    await pumpPage(tester);
    await scan(tester, '7751234000011');

    // Act & Assert
    await press(tester, LogicalKeyboardKey.numpadAdd);
    await press(tester, LogicalKeyboardKey.numpadAdd);
    expect(state().cart.lines.single.quantity, 3);
    await press(tester, LogicalKeyboardKey.numpadSubtract);
    expect(state().cart.lines.single.quantity, 2);
    await press(tester, LogicalKeyboardKey.delete);
    expect(state().cart.isEmpty, isTrue);
  });

  testWidgets('F2: the chilled toggle on the selected line (BR-16, BR-19)', (
    tester,
  ) async {
    // Arrange
    await pumpPage(tester);
    await scan(tester, '7750182000123');
    expect(state().cart.lines.single.isChilled, isFalse);

    // Act
    await press(tester, LogicalKeyboardKey.f2);

    // Assert
    expect(state().cart.lines.single.isChilled, isTrue);
    expect(state().cart.total, 500 + 50);
  });

  testWidgets('F4: "Trae todos" exchanges every empty, and no deposit is '
      'charged (F3a)', (tester) async {
    // Arrange
    await pumpPage(tester);
    await tester.enterText(find.byType(TextField), 'jaba');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(state().cart.depositTotal, 1600);

    // Act
    await press(tester, LogicalKeyboardKey.f4);
    await tester.tap(find.text(SalesStrings.exchangeAll));
    await press(tester, LogicalKeyboardKey.enter);

    // Assert
    expect(state().cart.depositTotal, 0);
    expect(state().cart.total, 4500);
  });

  testWidgets('BR-23: a line over the stock warns and still checks out', (
    tester,
  ) async {
    // Arrange
    await pumpPage(tester, rumStock: 1);

    // Act
    await scan(tester, '2*7751234000011');

    // Assert
    expect(find.text('Quedan 1 · se vende igual'), findsOneWidget);
    expect(state().canCheckout, isTrue);
  });

  testWidgets('F1 steps 6 to 10: Enter on the empty field opens checkout; the '
      'change shows, Enter records, the cart empties', (tester) async {
    // Arrange
    await pumpPage(tester);
    await scan(tester, '7751234000011');

    // Act
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '50');
    await tester.pumpAndSettle();
    expect(find.text(SalesStrings.change), findsOneWidget);
    await press(tester, LogicalKeyboardKey.enter);

    // Assert
    final params =
        verify(() => recordSale(captureAny())).captured.single
            as RecordSaleParams;
    expect(params.payments, const [
      SalePayment(method: PaymentMethod.cash, amount: 3200),
    ]);
    expect(state().cart.isEmpty, isTrue);
    expect(state().lastChange, 1800);
    expect(find.text('Venta N° 12 registrada'), findsOneWidget);
    expect(find.text('Recibió S/ 50.00 · Efectivo'), findsOneWidget);
    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets('F12 opens checkout; F6 pays it all by Yape', (tester) async {
    // Arrange
    await pumpPage(tester);
    await scan(tester, '7751234000011');

    // Act
    await press(tester, LogicalKeyboardKey.f12);
    await press(tester, LogicalKeyboardKey.f6);
    await press(tester, LogicalKeyboardKey.enter);

    // Assert
    final params =
        verify(() => recordSale(captureAny())).captured.single
            as RecordSaleParams;
    expect(params.payments, const [
      SalePayment(method: PaymentMethod.yape, amount: 3200),
    ]);
  });

  testWidgets('Enter on "Volver" goes back and charges nothing (found driving '
      'the app, 2026-12-11)', (tester) async {
    for (final key in [
      LogicalKeyboardKey.enter,
      LogicalKeyboardKey.numpadEnter,
    ]) {
      // Arrange
      await pumpPage(tester);
      await scan(tester, '7751234000011');
      await press(tester, LogicalKeyboardKey.f12);

      // Act — Tab from the amount lands on "Volver".
      await press(tester, LogicalKeyboardKey.tab);
      expect(
        Focus.of(tester.element(find.text(SalesStrings.back))).hasFocus,
        isTrue,
      );
      await press(tester, key);

      // Assert
      expect(find.byType(Dialog), findsNothing);
      expect(state().cart.total, 3200);
      verifyNever(() => recordSale(any()));
    }
  });

  testWidgets('BR-22: a mixed payment that does not add up is not sent', (
    tester,
  ) async {
    // Arrange
    await pumpPage(tester);
    await scan(tester, '7751234000011');
    await press(tester, LogicalKeyboardKey.f12);

    // Act
    await press(tester, LogicalKeyboardKey.f9);
    await tester.enterText(find.byType(TextFormField).at(0), '10');
    await press(tester, LogicalKeyboardKey.enter);

    // Assert
    expect(find.textContaining('tienen que sumar'), findsOneWidget);
    verifyNever(() => recordSale(any()));
  });

  testWidgets('BR-120, ADR-0039: a refused mixed amount is quiet while she '
      'types, and Enter says so under its field', (tester) async {
    // Arrange: the Boleta open with nothing typed in it.
    await pumpPage(tester);
    await scan(tester, '7751234000011');
    await press(tester, LogicalKeyboardKey.f12);
    await press(tester, LogicalKeyboardKey.f4);
    await press(tester, LogicalKeyboardKey.f9);
    final yape = find.ancestor(
      of: find.text(SalesStrings.amountInvalid),
      matching: find.byType(TextFormField),
    );

    // Act: three decimals, which used to be rounded to S/ 1.53.
    await tester.enterText(find.byType(TextFormField).at(1), '1.526');
    await tester.pumpAndSettle();

    // Assert
    expect(find.text(SalesStrings.amountInvalid), findsNothing);

    // Act: the parts do not add up, and Enter still says what is wrong.
    await press(tester, LogicalKeyboardKey.enter);

    // Assert
    expect(yape, findsOneWidget);
    expect(tester.widget<TextFormField>(yape).controller!.text, '1.526');
    verifyNever(() => recordSale(any()));
  });

  testWidgets('a click on an empty part of the checkout keeps the '
      'keyboard', (tester) async {
    // Arrange
    await pumpPage(tester);
    await scan(tester, '7751234000011');
    await press(tester, LogicalKeyboardKey.f12);

    // Act
    await tester.tap(
      find.text(SalesStrings.receivedHelp),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    await press(tester, LogicalKeyboardKey.f6);

    // Assert
    expect(find.text('Cobra S/ 32.00 con Yape.'), findsOneWidget);

    // Act
    await tester.tap(
      find.text('Cobra S/ 32.00 con Yape.'),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    await press(tester, LogicalKeyboardKey.enter);

    // Assert
    final params =
        verify(() => recordSale(captureAny())).captured.single
            as RecordSaleParams;
    expect(params.payments.single.method, PaymentMethod.yape);
  });

  testWidgets('BR-120: a cash amount that cannot be read shows no change', (
    tester,
  ) async {
    // Arrange
    await pumpPage(tester);
    await scan(tester, '7751234000011');
    await press(tester, LogicalKeyboardKey.f12);

    // Act
    await tester.enterText(find.byType(TextFormField), '50.000');
    await tester.pumpAndSettle();

    // Assert: "S/ 0.00" would read as if the amount were exact.
    expect(find.text('S/ 0.00'), findsNothing);
    expect(find.text(SalesStrings.noValue), findsOneWidget);
  });

  testWidgets('BR-120: a mixed amount that cannot be read never shows the '
      'payment as complete', (tester) async {
    // Arrange
    await pumpPage(tester);
    await scan(tester, '7751234000011');
    await press(tester, LogicalKeyboardKey.f12);
    await press(tester, LogicalKeyboardKey.f9);

    // Act: the cash alone covers the total.
    await tester.enterText(find.byType(TextFormField).at(0), '32');
    await tester.enterText(find.byType(TextFormField).at(1), '1.526');
    await tester.pumpAndSettle();

    // Assert
    expect(find.text(SalesStrings.mixedComplete), findsNothing);
    expect(find.text(SalesStrings.noValue), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('BR-120: what is missing is not filled in while an amount '
      'cannot be read, and what she typed stays', (tester) async {
    // Arrange
    await pumpPage(tester);
    await scan(tester, '7751234000011');
    await press(tester, LogicalKeyboardKey.f12);
    await press(tester, LogicalKeyboardKey.f9);
    final fillRest = find.widgetWithText(
      OutlinedButton,
      'Poner lo que falta en Yape',
    );
    final yape = find.byType(TextFormField).at(1);

    // Act
    await tester.tap(yape);
    await tester.enterText(yape, '1.526');
    await tester.pumpAndSettle();
    await tester.tap(fillRest);
    await tester.pumpAndSettle();

    // Assert
    expect(tester.widget<OutlinedButton>(fillRest).onPressed, isNull);
    expect(tester.widget<TextFormField>(yape).controller!.text, '1.526');

    // Act: once it can be read, the rest is worked out again.
    await tester.enterText(yape, '2');
    await tester.pumpAndSettle();
    await tester.tap(fillRest);
    await tester.pumpAndSettle();

    // Assert
    expect(tester.widget<TextFormField>(yape).controller!.text, '32.00');
  });

  testWidgets('BR-22: a mixed payment records each part', (tester) async {
    // Arrange
    await pumpPage(tester);
    await scan(tester, '7751234000011');
    await press(tester, LogicalKeyboardKey.f12);

    // Act
    await press(tester, LogicalKeyboardKey.f9);
    await tester.enterText(find.byType(TextFormField).at(0), '12');
    await tester.enterText(find.byType(TextFormField).at(2), '20');
    await press(tester, LogicalKeyboardKey.enter);

    // Assert
    final params =
        verify(() => recordSale(captureAny())).captured.single
            as RecordSaleParams;
    expect(params.payments, const [
      SalePayment(method: PaymentMethod.cash, amount: 1200),
      SalePayment(method: PaymentMethod.plin, amount: 2000),
    ]);
  });

  testWidgets('received below the total is refused under its field', (
    tester,
  ) async {
    // Arrange
    await pumpPage(tester);
    await scan(tester, '7751234000011');
    await press(tester, LogicalKeyboardKey.f12);

    // Act
    await tester.enterText(find.byType(TextFormField), '20');
    await press(tester, LogicalKeyboardKey.enter);

    // Assert
    expect(find.text(SalesStrings.receivedTooLow), findsOneWidget);
    expect(find.text(SalesStrings.missing), findsOneWidget);
    verifyNever(() => recordSale(any()));
  });

  testWidgets('BR-20: with no open session it says so and does not open '
      'checkout', (tester) async {
    // Arrange
    await pumpPage(tester, status: const SellingStatus.noOpenSession());
    await scan(tester, '7751234000011');

    // Act
    await press(tester, LogicalKeyboardKey.f12);

    // Assert
    expect(find.textContaining(SalesStrings.noOpenSessionLead), findsOneWidget);
    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets('BR-76: a session from an earlier day blocks checkout too', (
    tester,
  ) async {
    await pumpPage(
      tester,
      status: SellingStatus.earlierDaySession(
        businessDay: DateTime(2026, 12, 9),
        daysBehind: 1,
      ),
    );
    expect(
      find.textContaining('La caja abierta es del miércoles 9 dic. Ciérrala'),
      findsOneWidget,
    );
    await scan(tester, '7751234000011');
    expect(
      find.text('La caja abierta es de ayer. Ciérrala y abre la de hoy.'),
      findsOneWidget,
    );
    expect(state().canCheckout, isFalse);
  });

  group('BR-128: the license', () {
    final until = DateTime(2027, 3, 26);
    final today = DateTime(2027, 4, 20);
    const loadIt = 'Carga la licencia para cobrar.';

    /// The notice, whole, and what is under Cobrar with a line in the cart.
    final notices = [
      (
        status: const LicenseStatus.none(),
        text:
            'Esta computadora no tiene licencia. Puedes armar la venta, pero '
            'para cobrar hay que cargar una.',
        reason: loadIt,
      ),
      (
        status: LicenseStatus.expiring(until: until, isLastDay: false),
        text:
            'La licencia vence el 26/03/2027. Pide la renovación. No pierdes '
            'los días que quedan.',
        reason: SalesStrings.checkoutOrEnter,
      ),
      (
        status: LicenseStatus.expiring(until: until, isLastDay: true),
        text:
            'La licencia vence hoy. Pide la renovación. Puedes vender hasta '
            'el 02/04/2027.',
        reason: SalesStrings.checkoutOrEnter,
      ),
      (
        status: LicenseStatus.grace(until: until),
        text:
            'La licencia venció el 26/03/2027. Puedes vender hasta el '
            '02/04/2027. Pide la renovación.',
        reason: SalesStrings.checkoutOrEnter,
      ),
      (
        status: LicenseStatus.expired(until: until, now: today),
        text:
            'La licencia venció el 26/03/2027. Para cobrar hay que cargar una '
            'nueva.',
        reason: loadIt,
      ),
      (
        status: LicenseStatus.clockBehind(now: today),
        text:
            'La fecha de esta computadora está atrasada: dice 20/04/2027. '
            'Corrígela en Windows para cobrar.',
        reason: 'Corrige la fecha de la computadora para cobrar.',
      ),
      (
        status: const LicenseStatus.unreadable(),
        text:
            'No se pudo leer la licencia. Cierra el programa y vuelve a '
            'abrirlo.',
        reason: 'No se pudo leer la licencia.',
      ),
    ];

    for (final (:status, :text, :reason) in notices) {
      testWidgets('the notice of $status, and what is under Cobrar', (
        tester,
      ) async {
        licensing.status = status;
        await pumpPage(tester);
        await scan(tester, '7751234000011');

        final banner = tester.widget<SaleBanner>(find.byType(SaleBanner));
        expect(banner.lead + banner.rest, text);
        expect(banner.actionLabel, 'Ver licencia');
        expect(banner.isError, !status.sells);
        expect(find.text(reason), findsOneWidget);

        // The button, F12 and Enter.
        final opens = status.sells ? findsOneWidget : findsNothing;
        expect(
          tester
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, SalesStrings.checkout),
              )
              .enabled,
          status.sells,
        );
        await press(tester, LogicalKeyboardKey.f12);
        expect(find.byType(Dialog), opens);
        if (status.sells) await press(tester, LogicalKeyboardKey.escape);
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
        expect(find.byType(Dialog), opens);
        expect(state().cart.lines, hasLength(1));
      });
    }

    testWidgets('one that is active, or not needed, says nothing', (
      tester,
    ) async {
      await pumpPage(tester);
      expect(find.byType(SaleBanner), findsNothing);

      licensing.status = const LicenseStatus.notRequired();
      await tester.pumpAndSettle();
      expect(find.byType(SaleBanner), findsNothing);
    });

    testWidgets('until it is known, Cobrar is off with no notice', (
      tester,
    ) async {
      final unknown = MockLicenseRepository();
      when(unknown.watchStatus).thenAnswer((_) => const Stream.empty());
      await pumpPage(tester, license: unknown);
      await scan(tester, '7751234000011');

      await press(tester, LogicalKeyboardKey.f12);

      expect(find.byType(Dialog), findsNothing);
      expect(find.byType(SaleBanner), findsNothing);
      expect(find.text(SalesStrings.checkoutOrEnter), findsOneWidget);
    });

    testWidgets('its notice goes above the one of the cash session, and its '
        'reason first; an empty cart, and a line no longer sold, go '
        'before', (tester) async {
      // Arrange
      final catalog = StreamController<List<SellablePackaging>>();
      addTearDown(catalog.close);
      licensing.status = const LicenseStatus.none();
      catalog.add([rum()]);
      await pumpPage(
        tester,
        status: const SellingStatus.noOpenSession(),
        catalog: catalog.stream,
      );

      // Assert
      expect(
        tester
            .widgetList<SaleBanner>(find.byType(SaleBanner))
            .map((banner) => banner.lead),
        ['Esta computadora no tiene licencia.', SalesStrings.noOpenSessionLead],
      );
      expect(find.text(SalesStrings.reasonEmpty), findsOneWidget);
      await scan(tester, '7751234000011');
      expect(find.text(loadIt), findsOneWidget);
      catalog.add([pilsenBottle()]);
      await tester.pumpAndSettle();
      expect(find.text(SalesStrings.reasonUnavailable), findsOneWidget);
    });

    testWidgets('a clock corrected turns Cobrar on, with the cart as it '
        'was', (tester) async {
      licensing.status = LicenseStatus.clockBehind(now: today);
      await pumpPage(tester);
      await scan(tester, '7751234000011');

      licensing.status = LicenseStatus.active(until: until);
      await tester.pumpAndSettle();
      await press(tester, LogicalKeyboardKey.f12);

      expect(find.byType(SaleBanner), findsNothing);
      expect(find.byType(Dialog), findsOneWidget);
    });

    testWidgets('a grace that ends with the checkout open is refused in the '
        'dialog, and the cart stays', (tester) async {
      when(() => recordSale(any())).thenAnswer((_) async {
        licensing.status = LicenseStatus.expired(until: until, now: today);
        return const Error(
          AppError.business(
            message: SalesStrings.licenseMissing,
            code: 'BR-128',
            context: null,
          ),
        );
      });
      licensing.status = LicenseStatus.grace(until: until);
      await pumpPage(tester);
      await scan(tester, '7751234000011');

      await press(tester, LogicalKeyboardKey.f12);
      await tester.enterText(find.byType(TextFormField), '50');
      await press(tester, LogicalKeyboardKey.enter);

      expect(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text(SalesStrings.licenseMissing),
        ),
        findsOneWidget,
      );
      await press(tester, LogicalKeyboardKey.escape);
      expect(state().cart.lines, hasLength(1));
      expect(find.text(loadIt), findsOneWidget);
    });
  });

  testWidgets('F3: the quantity dialog sets the selected line', (tester) async {
    // Arrange
    await pumpPage(tester);
    await scan(tester, '7751234000011');

    // Act
    await press(tester, LogicalKeyboardKey.f3);
    await tester.enterText(find.byType(TextFormField), '24');
    await press(tester, LogicalKeyboardKey.enter);

    // Assert
    expect(state().cart.lines.single.quantity, 24);
  });

  testWidgets('BR-93: an unknown code stays in the field with a notice; Esc '
      'clears both', (tester) async {
    // Arrange
    await pumpPage(tester);

    // Act
    await scan(tester, '9990000000001');

    // Assert
    expect(
      find.textContaining('No encontramos el código 9990000000001.'),
      findsOneWidget,
    );
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '9990000000001',
    );
    expect(state().quickAddToken, 0);

    // Act
    await press(tester, LogicalKeyboardKey.escape);

    // Assert
    expect(state().unknownBarcode, isNull);
    expect(find.textContaining('No encontramos'), findsNothing);
  });

  testWidgets('F1 shows every key of the screen', (tester) async {
    // Arrange
    await pumpPage(tester);

    // Act
    await press(tester, LogicalKeyboardKey.f1);

    // Assert
    expect(find.text(SalesStrings.keyboardTitle), findsOneWidget);
    expect(find.text(SalesStrings.helpF4), findsOneWidget);
  });

  testWidgets('P2: the empty screen is ready for the next customer, and says '
      'why Cobrar is off', (tester) async {
    await pumpPage(tester);

    expect(find.text(SalesStrings.emptyCartTitle), findsOneWidget);
    expect(find.text(SalesStrings.reasonEmpty), findsOneWidget);
    expect(find.text('Sin productos'), findsOneWidget);
  });

  testWidgets('P3: name results float over the cart, which does not move', (
    tester,
  ) async {
    // Arrange
    await pumpPage(tester);
    await scan(tester, '7751234000011');
    final before = tester.getRect(find.byType(CartTable));

    // Act
    await tester.enterText(find.byType(TextField), '3*pilsen');
    await tester.pumpAndSettle();

    // Assert
    expect(tester.getRect(find.byType(CartTable)), before);
    expect(find.textContaining('2 resultados para «pilsen»'), findsOneWidget);
    expect(find.text('agrega 3'), findsOneWidget);
    expect(find.text('Cantidad: 3'), findsOneWidget);
    expect(find.text(SalesStrings.hintResult), findsOneWidget);
  });

  testWidgets('P5, BR-23: no stock is a danger chip and still sells', (
    tester,
  ) async {
    await pumpPage(tester, rumStock: 0);
    await scan(tester, '7751234000011');

    expect(find.text(SalesStrings.stockNone), findsOneWidget);
    expect(state().canCheckout, isTrue);
  });

  testWidgets('P5, BR-23: a negative stock asks for the inventory', (
    tester,
  ) async {
    await pumpPage(tester, rumStock: -2);
    await scan(tester, '7751234000011');

    expect(find.text('Stock −2 · revisa el inventario'), findsOneWidget);
    expect(state().canCheckout, isTrue);
  });

  testWidgets('P1, D1: a partial exchange shows its pips and deposits; all '
      'brought back reads "Devuelve todo"', (tester) async {
    // Arrange
    await pumpPage(tester);
    await tester.enterText(find.byType(TextField), 'jaba');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    // Act: 8 of the 12 bottles, the crate kept.
    await press(tester, LogicalKeyboardKey.f4);
    await tester.enterText(find.byType(TextFormField).first, '8');
    await tester.pumpAndSettle();
    expect(find.text('Se cobran 4 depósitos · S/ 2.00'), findsOneWidget);
    await press(tester, LogicalKeyboardKey.enter);

    // Assert
    expect(find.text('4 depósitos · S/ 2.00'), findsOneWidget);
    expect(find.text('1 depósito · S/ 10.00'), findsOneWidget);

    // Act: everything back.
    await press(tester, LogicalKeyboardKey.f4);
    await tester.tap(find.text(SalesStrings.exchangeAll));
    await press(tester, LogicalKeyboardKey.enter);

    // Assert
    expect(find.text(SalesStrings.returnsAll), findsNWidgets(2));
  });

  testWidgets('D2: the quick amounts round up from the total and show the '
      'change', (tester) async {
    // Arrange
    await pumpPage(tester);
    await scan(tester, '7751234000011');
    await press(tester, LogicalKeyboardKey.f12);

    // Act
    await tester.tap(find.text('S/ 50.00'));
    await tester.pumpAndSettle();

    // Assert
    expect(find.text('S/ 100.00'), findsOneWidget);
    expect(find.text('S/ 18.00'), findsOneWidget);
    expect(find.text('S/ 50.00 − S/ 32.00'), findsOneWidget);
  });

  testWidgets('D4, BR-22: a mixed payment over the total says by how much, '
      'and confirming stays off', (tester) async {
    // Arrange
    await pumpPage(tester);
    await scan(tester, '7751234000011');
    await press(tester, LogicalKeyboardKey.f12);
    await press(tester, LogicalKeyboardKey.f9);

    // Act
    await tester.enterText(find.byType(TextFormField).at(0), '40');
    await tester.pumpAndSettle();

    // Assert
    expect(find.text(SalesStrings.mixedOver), findsOneWidget);
    expect(find.text('S/ 8.00'), findsOneWidget);
    final confirm = tester.widget<FilledButton>(
      find.ancestor(
        of: find.text(SalesStrings.confirmCheckout),
        matching: find.byType(FilledButton),
      ),
    );
    expect(confirm.onPressed, isNull);
  });

  testWidgets('PR #10 review, B1: a line no longer sold is marked and blocks '
      'checkout until it is removed', (tester) async {
    // Arrange
    final catalog = StreamController<List<SellablePackaging>>();
    addTearDown(catalog.close);
    await pumpPage(tester, catalog: catalog.stream);
    catalog.add([pilsenBottle(), pilsenCrate(), rum()]);
    await tester.pumpAndSettle();
    await scan(tester, '7751234000011');

    // Act: the rum is deactivated from the catalog meanwhile.
    catalog.add([pilsenBottle(), pilsenCrate()]);
    await tester.pumpAndSettle();

    // Assert
    expect(find.text(SalesStrings.lineUnavailable), findsOneWidget);
    expect(find.text(SalesStrings.reasonUnavailable), findsOneWidget);
    expect(state().canCheckout, isFalse);

    // Act: she removes it.
    await press(tester, LogicalKeyboardKey.delete);

    // Assert
    expect(find.text(SalesStrings.lineUnavailable), findsNothing);
    expect(state().cart.isEmpty, isTrue);
  });

  testWidgets('PR #10 review, B2 and suggestion 5: a typed quantity out of '
      'range is refused and stays in the field', (tester) async {
    // Arrange
    await pumpPage(tester);

    // Act
    await scan(tester, '0*7751234000011');

    // Assert
    expect(
      find.text(
        'La cantidad va de 1 a 999,999. Corrígela y vuelve a dar Enter.',
      ),
      findsOneWidget,
    );
    expect(state().cart.isEmpty, isTrue);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '0*7751234000011',
    );
  });

  testWidgets('fits the store\'s 1366×768 screen with a full cart', (
    tester,
  ) async {
    // Arrange
    await pumpPage(tester);

    // Act
    await scan(tester, '7751234000011');
    await scan(tester, '7750182000123');
    await tester.enterText(find.byType(TextField), 'jaba');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    // Assert
    expect(tester.takeException(), isNull);
  });

  group('BR-111, D50.3: closing the program', () {
    final question = find.text(SalesStrings.discardQuestionOne);

    /// What Windows asks the app when she closes its window.
    Future<AppExitResponse> closeWindow(WidgetTester tester) async {
      final answer = tester.binding.handleRequestAppExit();
      await tester.pumpAndSettle();
      // Before the answer, which would never come while it asks.
      expect(question, findsNothing);
      return answer;
    }

    testWidgets('with products in the cart asks first: "Volver" keeps the '
        'program and the cart, "Descartar" closes it', (tester) async {
      // Arrange
      await pumpPage(tester);
      await scan(tester, '7751234000011');

      // Act
      final kept = tester.binding.handleRequestAppExit();
      await tester.pumpAndSettle();
      expect(question, findsOneWidget);
      await tester.tap(find.text(SalesStrings.discardBack));
      await tester.pumpAndSettle();

      // Assert
      expect(await kept, AppExitResponse.cancel);
      expect(state().cart.total, 3200);

      // Act
      final closed = tester.binding.handleRequestAppExit();
      await tester.pumpAndSettle();
      await tester.tap(find.text(SalesStrings.discardConfirm));
      await tester.pumpAndSettle();

      // Assert
      expect(await closed, AppExitResponse.exit);
    });

    testWidgets('asks from another tab too, and once', (tester) async {
      // Arrange
      await pumpPage(tester);
      await scan(tester, '7751234000011');
      await setTabShown(tester, shown: false);

      // Act
      final first = tester.binding.handleRequestAppExit();
      await tester.pumpAndSettle();
      final second = tester.binding.handleRequestAppExit();
      await tester.pumpAndSettle();

      // Assert
      expect(question, findsOneWidget);
      expect(await second, AppExitResponse.cancel);
      await tester.tap(find.text(SalesStrings.discardBack));
      await tester.pumpAndSettle();
      expect(await first, AppExitResponse.cancel);
    });

    testWidgets('over the checkout, "Volver" goes back to it as it was', (
      tester,
    ) async {
      // Arrange
      await pumpPage(tester);
      await scan(tester, '7751234000011');
      await press(tester, LogicalKeyboardKey.f12);
      await tester.enterText(find.byType(TextFormField), '50');
      await tester.pumpAndSettle();

      // Act
      final answer = tester.binding.handleRequestAppExit();
      await tester.pumpAndSettle();
      expect(question, findsOneWidget);
      await tester.tap(find.text(SalesStrings.discardBack).last);
      await tester.pumpAndSettle();

      // Assert
      expect(await answer, AppExitResponse.cancel);
      expect(find.text(SalesStrings.change), findsOneWidget);
      expect(find.text('50'), findsOneWidget);
    });

    testWidgets('while the sale is recorded it does not close nor ask, and '
        'then it closes', (tester) async {
      // Arrange — a sale that has not answered yet.
      final answer = Completer<Result<RecordedSale, AppError>>();
      when(() => recordSale(any())).thenAnswer((_) => answer.future);
      await pumpPage(tester);
      await scan(tester, '7751234000011');
      await press(tester, LogicalKeyboardKey.f12);
      await press(tester, LogicalKeyboardKey.f6);
      await press(tester, LogicalKeyboardKey.enter);
      expect(state().isSaving, isTrue);

      // Act & Assert
      expect(await closeWindow(tester), AppExitResponse.cancel);

      // Act — recorded: the cart is empty.
      answer.complete(const Success(recorded));
      await tester.pumpAndSettle();

      // Assert
      expect(state().lastSale, recorded);
      expect(await closeWindow(tester), AppExitResponse.exit);
    });

    testWidgets('with an empty cart closes without asking', (tester) async {
      await pumpPage(tester);

      expect(await closeWindow(tester), AppExitResponse.exit);
    });
  });

  group('checkout: the Boleta — BR-41 to BR-43', () {
    const due = 'Venta de más de S/ 5.00: corresponde darle boleta al cliente.';

    Future<void> checkout(WidgetTester tester, String scanned) async {
      when(repository.watchBoletaBook)
          .thenAnswer((_) => Stream.value(testBoletaBook));
      await pumpPage(tester);
      await scan(tester, scanned);
      await press(tester, LogicalKeyboardKey.f12);
    }

    RecordSaleParams sent() =>
        verify(() => recordSale(captureAny())).captured.single
            as RecordSaleParams;

    testWidgets('a sale over S/ 5 says it is due, and Enter still '
        'charges', (tester) async {
      // Arrange
      await checkout(tester, '7751234000011');
      expect(find.text(due), findsOneWidget);

      // Act
      await press(tester, LogicalKeyboardKey.f6);
      await press(tester, LogicalKeyboardKey.enter);

      // Assert
      expect(sent().boleta, isNull);
    });

    testWidgets('a beer of S/ 4.50 is not due, though its deposit takes the '
        'total to S/ 5.00', (tester) async {
      await checkout(tester, '7750182000123');
      expect(find.text(due), findsNothing);
      expect(find.text(SalesStrings.boletaToggle), findsOneWidget);
    });

    testWidgets('F4 takes the next number by itself, and Enter records it '
        'with the sale', (tester) async {
      // Arrange
      await checkout(tester, '7751234000011');
      await press(tester, LogicalKeyboardKey.f6);

      // Act
      await press(tester, LogicalKeyboardKey.f4);
      expect(find.text('Boleta 001-000046'), findsOneWidget);
      expect(find.text(BoletaStrings.series), findsNothing);
      expect(find.text(due), findsNothing);
      await press(tester, LogicalKeyboardKey.enter);

      // Assert
      expect(sent().boleta, testBoleta);
    });

    testWidgets('F4 starts at the series before the first Boleta', (
      tester,
    ) async {
      // Arrange
      when(repository.watchBoletaBook).thenAnswer(
        (_) => Stream.value(
          testBoletaBook.copyWith(nextSeries: null, nextNumber: null),
        ),
      );
      await pumpPage(tester);
      await scan(tester, '7751234000011');
      await press(tester, LogicalKeyboardKey.f12);

      // Act
      await press(tester, LogicalKeyboardKey.f4);

      // Assert
      final series = tester.widget<EditableText>(
        find.descendant(
          of: find.widgetWithText(TextFormField, BoletaStrings.series),
          matching: find.byType(EditableText),
        ),
      );
      expect(series.focusNode.hasFocus, isTrue);
    });

    testWidgets('the number can be changed when the paper is another: Enter '
        'on the button opens the fields, and charges nothing', (tester) async {
      // Arrange
      await checkout(tester, '7751234000011');
      await press(tester, LogicalKeyboardKey.f4);

      // Act
      Focus.of(tester.element(find.text(BoletaStrings.changeWithId)))
          .requestFocus();
      await tester.pump();
      await press(tester, LogicalKeyboardKey.enter);
      verifyNever(() => recordSale(any()));
      await tester.enterText(
        find.widgetWithText(TextFormField, BoletaStrings.number),
        '60',
      );
      await press(tester, LogicalKeyboardKey.enter);

      // Assert
      expect(sent().boleta, testBoleta.copyWith(number: '000060'));
    });

    testWidgets('a refused sale says why in the dialog, with what she typed '
        'still there, and nothing on the screen behind', (tester) async {
      // Arrange
      const why = 'La boleta 001-000046 ya está anotada en la venta N° 7.';
      when(() => recordSale(any())).thenAnswer(
        (_) async => const Error(
          AppError.business(message: why, code: 'BR-41', context: null),
        ),
      );
      await checkout(tester, '7751234000011');
      await tester.enterText(find.byType(TextFormField).first, '50');
      await press(tester, LogicalKeyboardKey.f4);

      // Act
      await press(tester, LogicalKeyboardKey.enter);

      // Assert
      expect(
        find.descendant(of: find.byType(Dialog), matching: find.text(why)),
        findsOneWidget,
      );
      expect(find.text(why), findsOneWidget);
      expect(find.text('50'), findsOneWidget);

      // Act — the second attempt goes through.
      when(() => recordSale(any()))
          .thenAnswer((_) async => const Success(recorded));
      await press(tester, LogicalKeyboardKey.enter);

      // Assert
      expect(find.byType(Dialog), findsNothing);
      expect(state().lastChange, 1800);
    });

    testWidgets('a DNI typed before F4 put the Boleta away is not kept, '
        'unseen, when F4 brings it back', (tester) async {
      // Arrange
      await checkout(tester, '7751234000011');
      await press(tester, LogicalKeyboardKey.f6);
      await press(tester, LogicalKeyboardKey.f4);
      await tester.tap(find.text(BoletaStrings.changeWithId));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, BoletaStrings.idNumberOptional),
        '01234567',
      );

      // Act
      await press(tester, LogicalKeyboardKey.f4);
      await press(tester, LogicalKeyboardKey.f4);
      await press(tester, LogicalKeyboardKey.enter);

      // Assert
      expect(sent().boleta, testBoleta);
    });

    testWidgets('going back while it saves keeps the dialog until the answer, '
        'so a refusal is still read', (tester) async {
      // Arrange
      const why = 'La boleta 001-000046 ya está anotada en la venta N° 7.';
      final answer = Completer<Result<RecordedSale, AppError>>();
      when(() => recordSale(any())).thenAnswer((_) => answer.future);
      await checkout(tester, '7751234000011');
      await press(tester, LogicalKeyboardKey.f6);
      await press(tester, LogicalKeyboardKey.enter);

      // Act
      await press(tester, LogicalKeyboardKey.escape);
      await tester.tap(find.text(SalesStrings.back));
      await tester.pumpAndSettle();
      answer.complete(
        const Error(
          AppError.business(message: why, code: 'BR-41', context: null),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(why), findsOneWidget);

      // Act — with the answer read, she can go back.
      await press(tester, LogicalKeyboardKey.escape);

      // Assert
      expect(find.byType(Dialog), findsNothing);
      expect(find.byType(SalePageBody), findsOneWidget);
    });

    testWidgets('a question opened over it while it saves stays, and the '
        'dialog closes itself', (tester) async {
      // Arrange
      final answer = Completer<Result<RecordedSale, AppError>>();
      when(() => recordSale(any())).thenAnswer((_) => answer.future);
      await checkout(tester, '7751234000011');
      await press(tester, LogicalKeyboardKey.f6);
      await press(tester, LogicalKeyboardKey.enter);

      // Act, Assert
      await expectClosesUnderQuestion(
        tester,
        dialog: find.byType(Dialog),
        answerSave: () => answer.complete(const Success(recorded)),
      );
      expect(state().lastSale, recorded);
    });

    testWidgets('Esc in the same instant as Enter closes the dialog alone, '
        'not the page behind', (tester) async {
      // Arrange
      final answer = Completer<Result<RecordedSale, AppError>>();
      when(() => recordSale(any())).thenAnswer((_) => answer.future);
      await checkout(tester, '7751234000011');
      await press(tester, LogicalKeyboardKey.f6);

      // Act — no frame between the keys; the sale is recorded while the
      // dialog fades out.
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      answer.complete(const Success(recorded));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(Dialog), findsNothing);
      expect(find.byType(SalePageBody), findsOneWidget);
      expect(state().lastSale, recorded);
    });

    testWidgets('a sale the screen did not take says so in the dialog, instead '
        'of closing as if it was recorded', (tester) async {
      // Arrange — another save is under way, so the event is dropped.
      final first = Completer<Result<RecordedSale, AppError>>();
      when(() => recordSale(any())).thenAnswer((_) => first.future);
      await checkout(tester, '7751234000011');
      await press(tester, LogicalKeyboardKey.f6);
      bloc.add(
        const SaleEvent.checkoutConfirmed(
          payments: [SalePayment(method: PaymentMethod.yape, amount: 3200)],
          change: 0,
        ),
      );
      await tester.pumpAndSettle();

      // Act
      await press(tester, LogicalKeyboardKey.enter);
      await tester.pump(Submission.startWindow);
      await tester.pumpAndSettle();

      // Assert
      expect(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text(AppStrings.notAnswered),
        ),
        findsOneWidget,
      );
      first.complete(const Success(recorded));
      await tester.pumpAndSettle();
    });

    testWidgets('F4 again puts it away: the sale goes without one', (
      tester,
    ) async {
      // Arrange
      await checkout(tester, '7751234000011');
      await press(tester, LogicalKeyboardKey.f6);

      // Act
      await press(tester, LogicalKeyboardKey.f4);
      await press(tester, LogicalKeyboardKey.f4);
      await press(tester, LogicalKeyboardKey.enter);

      // Assert
      expect(sent().boleta, isNull);
    });

    testWidgets('INV-14: over S/ 700 it asks for the DNI, and does not '
        'charge until it has it', (tester) async {
      // Arrange
      await checkout(tester, '22*7751234000011');
      await press(tester, LogicalKeyboardKey.f6);
      await press(tester, LogicalKeyboardKey.f4);

      // Act
      await press(tester, LogicalKeyboardKey.enter);

      // Assert
      expect(
        find.text('Para una boleta de más de S/ 700.00 hace falta el DNI.'),
        findsOneWidget,
      );
      verifyNever(() => recordSale(any()));

      // Act
      await tester.enterText(
        find.widgetWithText(TextFormField, BoletaStrings.idNumber),
        '01234567',
      );
      await press(tester, LogicalKeyboardKey.enter);

      // Assert
      expect(sent().boleta?.customerIdNumber, '01234567');
    });

    testWidgets('mixed payment, the Boleta and its errors fit the store '
        'screen (ADR-0038)', (tester) async {
      // Arrange
      await checkout(tester, '22*7751234000011');
      await press(tester, LogicalKeyboardKey.f9);
      await tester.enterText(find.byType(TextFormField).at(0), '704');
      await press(tester, LogicalKeyboardKey.f4);

      // Act — an overflow would fail the test.
      await press(tester, LogicalKeyboardKey.enter);

      // Assert
      expect(find.textContaining('hace falta el DNI'), findsOneWidget);
      verifyNever(() => recordSale(any()));
    });
  });

  group('checkout: the tab — F9, BR-80 to BR-82', () {
    const ana = TabCustomer(
      id: 'c-ana',
      name: 'Ana',
      phone: '900 000 000',
      balance: 1000,
      creditLimit: 4000,
    );
    const beto = TabCustomer(
      id: 'c-beto',
      name: 'Beto',
      phone: null,
      balance: 0,
      creditLimit: 0,
    );

    Future<void> checkout(
      WidgetTester tester, {
      List<TabCustomer> customers = const [ana, beto],
    }) async {
      when(repository.watchTabCustomers)
          .thenAnswer((_) => Stream.value(customers));
      await pumpPage(tester);
      await scan(tester, '7751234000011');
      await press(tester, LogicalKeyboardKey.f12);
    }

    RecordSaleParams sent() =>
        verify(() => recordSale(captureAny())).captured.single
            as RecordSaleParams;

    testWidgets('F3, the arrows and Enter put it all on a customer\'s tab, '
        'with no mouse', (tester) async {
      // Arrange
      await checkout(tester);

      // Act — nobody picked yet: confirming is off.
      await press(tester, LogicalKeyboardKey.f3);
      expect(find.text(SalesStrings.tabPickToConfirm), findsOneWidget);
      await press(tester, LogicalKeyboardKey.arrowDown);
      await press(tester, LogicalKeyboardKey.arrowDown);
      await press(tester, LogicalKeyboardKey.enter);

      // Assert — picked, not charged.
      verifyNever(() => recordSale(any()));
      expect(find.text('Con esta venta deberá S/ 32.00'), findsOneWidget);
      expect(find.text(SalesStrings.tabPickToConfirm), findsNothing);

      // Act
      await press(tester, LogicalKeyboardKey.enter);

      // Assert
      final params = sent();
      expect(params.customerId, 'c-beto');
      expect(params.payments, const [
        SalePayment(method: PaymentMethod.tab, amount: 3200),
      ]);
      // The last sale owes nothing back.
      expect(find.text('Fiado: S/ 32.00'), findsOneWidget);
      expect(find.text(SalesStrings.change), findsNothing);
    });

    testWidgets('BR-80: Enter alone picks nobody: she has to type or use the '
        'arrows', (tester) async {
      // Arrange
      await checkout(tester);

      // Act
      await press(tester, LogicalKeyboardKey.f3);
      await press(tester, LogicalKeyboardKey.enter);
      await press(tester, LogicalKeyboardKey.enter);
      await press(tester, LogicalKeyboardKey.enter);

      // Assert
      expect(find.text(SalesStrings.tabPickToConfirm), findsOneWidget);
      verifyNever(() => recordSale(any()));

      // Act: the first arrow starts at the first one.
      await press(tester, LogicalKeyboardKey.arrowDown);
      await press(tester, LogicalKeyboardKey.enter);

      // Assert
      expect(find.text('Con esta venta deberá S/ 42.00'), findsOneWidget);
    });

    testWidgets('BR-80: with the search cleared, Enter picks nobody '
        'again', (tester) async {
      // Arrange
      await checkout(tester);
      await press(tester, LogicalKeyboardKey.f3);
      final search = find.widgetWithText(
        TextField,
        SalesStrings.tabCustomerLabel,
      );

      // Act
      await tester.enterText(search, 'be');
      await tester.enterText(search, ' ');
      await press(tester, LogicalKeyboardKey.enter);

      // Assert
      expect(find.text(SalesStrings.tabPickToConfirm), findsOneWidget);
    });

    testWidgets('BR-83: says what will be left in their favour', (
      tester,
    ) async {
      // Arrange
      await checkout(
        tester,
        customers: [
          ana.copyWith(balance: -5000),
          beto.copyWith(balance: -3200),
        ],
      );
      await press(tester, LogicalKeyboardKey.f3);

      // Act
      await tester.tap(find.textContaining('Ana'));
      await tester.pumpAndSettle();

      // Assert
      expect(
        find.text('Con esta venta le quedan S/ 18.00 a su favor'),
        findsOneWidget,
      );

      // Act
      await tester.tap(find.text(SalesStrings.tabChange));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Beto'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Con esta venta queda sin deuda'), findsOneWidget);
    });

    testWidgets('confirming is in sight in a mixed payment with a tab, at the '
        'store screen (ADR-0038)', (tester) async {
      // Arrange
      await checkout(tester);
      await press(tester, LogicalKeyboardKey.f9);

      // Act
      await tester.enterText(find.byType(TextFormField).at(4), '12');
      await tester.pumpAndSettle();

      // Assert
      expect(
        find.text(SalesStrings.confirmCheckout).hitTestable(),
        findsOneWidget,
      );
      expect(find.text(SalesStrings.back).hitTestable(), findsOneWidget);
    });

    testWidgets('in a mixed payment, the customer the arrows reach and where '
        'the sale leaves them are in sight, at the store screen', (
      tester,
    ) async {
      // Arrange
      await checkout(
        tester,
        customers: [
          ana,
          beto,
          beto.copyWith(id: 'c-carla', name: 'Carla'),
          beto.copyWith(
            id: 'c-dora',
            name: 'Dora',
            balance: 1000,
            creditLimit: 1000,
          ),
        ],
      );
      await press(tester, LogicalKeyboardKey.f9);
      await tester.enterText(find.byType(TextFormField).at(4), '32');
      await tester.pumpAndSettle();
      await press(tester, LogicalKeyboardKey.enter);

      // Assert: the keyboard is in the search, with all of them in sight.
      for (final name in ['Ana', 'Beto', 'Carla', 'Dora']) {
        expect(find.textContaining(name).hitTestable(), findsOneWidget);
      }

      // Act / Assert
      for (final name in ['Ana', 'Beto', 'Carla', 'Dora']) {
        await press(tester, LogicalKeyboardKey.arrowDown);
        expect(find.textContaining(name).hitTestable(), findsOneWidget);
      }

      // Act
      await press(tester, LogicalKeyboardKey.enter);

      // Assert
      expect(
        find
            .text('Pasa su límite de S/ 10.00. Puedes fiarle igual.')
            .hitTestable(),
        findsOneWidget,
      );
    });

    testWidgets('BR-80: the arrows reach every customer found, also past the '
        'ones that fit', (tester) async {
      // Arrange
      const names = ['Ana Rosa', 'Carmen Rosa', 'Elena Rosales', 'Maria Rosa'];
      await checkout(
        tester,
        customers: [
          for (final name in [...names, 'Zoila Rosa'])
            beto.copyWith(id: 'c-$name', name: name),
        ],
      );
      await press(tester, LogicalKeyboardKey.f3);
      final search = find.widgetWithText(
        TextField,
        SalesStrings.tabCustomerLabel,
      );
      await tester.enterText(search, 'rosa');
      await tester.pumpAndSettle();
      expect(find.text('Ana Rosa').hitTestable(), findsOneWidget);
      expect(find.text('Zoila Rosa').hitTestable(), findsNothing);

      // Act — typing highlights the first one.
      for (var i = 0; i < names.length; i++) {
        await press(tester, LogicalKeyboardKey.arrowDown);
      }

      // Assert
      expect(find.text('Zoila Rosa').hitTestable(), findsOneWidget);
      expect(find.text('Ana Rosa').hitTestable(), findsNothing);

      // Act: another search starts again from the top.
      await tester.enterText(search, 'ros');
      await tester.pumpAndSettle();
      expect(find.text('Ana Rosa').hitTestable(), findsOneWidget);
      for (var i = 0; i < names.length; i++) {
        await press(tester, LogicalKeyboardKey.arrowDown);
      }
      await press(tester, LogicalKeyboardKey.enter);
      await press(tester, LogicalKeyboardKey.enter);

      // Assert
      expect(sent().customerId, 'c-Zoila Rosa');
    });

    testWidgets('BR-80: a whole name and Enter pick its owner, not whoever '
        'holds that name before in the alphabet', (tester) async {
      // Arrange
      await checkout(
        tester,
        customers: [
          for (final name in ['Ana Rosa', 'Rosa'])
            beto.copyWith(id: 'c-$name', name: name),
        ],
      );
      await press(tester, LogicalKeyboardKey.f3);

      // Act
      await tester.enterText(
        find.widgetWithText(TextField, SalesStrings.tabCustomerLabel),
        'rosa',
      );
      await press(tester, LogicalKeyboardKey.enter);
      await press(tester, LogicalKeyboardKey.enter);

      // Assert
      expect(sent().customerId, 'c-Rosa');
    });

    testWidgets('BR-80: the mouse reaches them too, and the bar says there '
        'are more', (tester) async {
      // Arrange
      await checkout(
        tester,
        customers: [
          for (var i = 1; i <= 9; i++)
            beto.copyWith(id: 'c-$i', name: 'Cliente $i'),
        ],
      );
      await press(tester, LogicalKeyboardKey.f3);
      expect(find.text('Cliente 9').hitTestable(), findsNothing);
      expect(
        tester
            .widget<Scrollbar>(
              find.ancestor(
                of: find.text('Cliente 1'),
                matching: find.byType(Scrollbar),
              ),
            )
            .thumbVisibility,
        isTrue,
      );

      // Act
      final mouse = TestPointer(1, PointerDeviceKind.mouse)
        ..hover(tester.getCenter(find.text('Cliente 1')));
      await tester.sendEventToBinding(mouse.scroll(const Offset(0, 400)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cliente 9'));
      await tester.pumpAndSettle();
      await press(tester, LogicalKeyboardKey.enter);

      // Assert
      expect(sent().customerId, 'c-9');
    });

    testWidgets('BR-43: that the Boleta is due, and the Boleta itself, are in '
        'sight in a mixed payment with a tab, at the store screen', (
      tester,
    ) async {
      // Arrange
      when(repository.watchBoletaBook)
          .thenAnswer((_) => Stream.value(testBoletaBook));
      await checkout(tester);
      await press(tester, LogicalKeyboardKey.f9);

      // Act
      await tester.enterText(find.byType(TextFormField).at(4), '32');
      await tester.pumpAndSettle();

      // Assert: while picking, and once picked.
      final due = find.textContaining('corresponde darle boleta').hitTestable();
      expect(due, findsOneWidget);
      await press(tester, LogicalKeyboardKey.enter);
      await press(tester, LogicalKeyboardKey.arrowDown);
      await press(tester, LogicalKeyboardKey.enter);
      expect(due, findsOneWidget);

      // Act
      await press(tester, LogicalKeyboardKey.f4);

      // Assert
      expect(tester.takeException(), isNull);
      expect(find.text(BoletaStrings.nextHelp).hitTestable(), findsOneWidget);
      expect(
        find.text(SalesStrings.confirmCheckout).hitTestable(),
        findsOneWidget,
      );
    });

    testWidgets('BR-82: over the limit it warns, and charges all the '
        'same', (tester) async {
      // Arrange
      await checkout(tester);
      await press(tester, LogicalKeyboardKey.f3);

      // Act
      await tester.enterText(
        find.widgetWithText(TextField, SalesStrings.tabCustomerLabel),
        'an',
      );
      await tester.pumpAndSettle();
      expect(find.text('Beto'), findsNothing);
      await press(tester, LogicalKeyboardKey.enter);

      // Assert
      expect(find.text('Con esta venta deberá S/ 42.00'), findsOneWidget);
      expect(
        find.text('Pasa su límite de S/ 40.00. Puedes fiarle igual.'),
        findsOneWidget,
      );
      await press(tester, LogicalKeyboardKey.enter);
      expect(sent().customerId, 'c-ana');
    });

    testWidgets('BR-120: an amount that cannot be read is named before asking '
        'for the customer', (tester) async {
      // Arrange
      await pumpPage(tester);
      await scan(tester, '7751234000011');
      await press(tester, LogicalKeyboardKey.f12);
      await press(tester, LogicalKeyboardKey.f9);

      // Act: the tab covers the total, the Yape part is unreadable.
      await tester.enterText(find.byType(TextFormField).at(4), '32');
      await tester.enterText(find.byType(TextFormField).at(1), '1.526');
      await press(tester, LogicalKeyboardKey.enter);

      // Assert
      expect(find.text(SalesStrings.amountInvalid), findsOneWidget);
      expect(find.text(SalesStrings.tabPickToConfirm), findsNothing);
      verifyNever(() => recordSale(any()));
    });

    testWidgets('BR-22: part in cash, the rest on the tab', (tester) async {
      // Arrange
      await checkout(tester);
      await press(tester, LogicalKeyboardKey.f9);
      await tester.enterText(find.byType(TextFormField).at(0), '20');
      await tester.enterText(find.byType(TextFormField).at(4), '12');
      await tester.pumpAndSettle();

      // Act — it adds up, but nobody was picked: Enter goes to pick them, the
      // arrow and Enter pick, and the last one charges.
      await press(tester, LogicalKeyboardKey.enter);
      expect(
        tester
            .widget<TextField>(
              find.widgetWithText(TextField, SalesStrings.tabCustomerLabel),
            )
            .focusNode!
            .hasFocus,
        isTrue,
      );
      await press(tester, LogicalKeyboardKey.arrowDown);
      await press(tester, LogicalKeyboardKey.enter);
      verifyNever(() => recordSale(any()));
      await press(tester, LogicalKeyboardKey.enter);

      // Assert
      final params = sent();
      expect(params.customerId, 'c-ana');
      expect(params.payments, const [
        SalePayment(method: PaymentMethod.cash, amount: 2000),
        SalePayment(method: PaymentMethod.tab, amount: 1200),
      ]);
    });

    testWidgets('a customer picked and then paid in cash is not sent', (
      tester,
    ) async {
      await checkout(tester);
      await press(tester, LogicalKeyboardKey.f3);
      await press(tester, LogicalKeyboardKey.arrowDown);
      await press(tester, LogicalKeyboardKey.enter);
      await press(tester, LogicalKeyboardKey.f5);
      await press(tester, LogicalKeyboardKey.enter);
      expect(sent().customerId, isNull);
    });

    testWidgets('"Cambiar cliente" goes back to the search', (tester) async {
      await checkout(tester);
      await press(tester, LogicalKeyboardKey.f3);
      await press(tester, LogicalKeyboardKey.arrowDown);
      await press(tester, LogicalKeyboardKey.enter);
      await tester.tap(find.text(SalesStrings.tabChange));
      await tester.pumpAndSettle();
      expect(find.text(SalesStrings.tabPickToConfirm), findsOneWidget);
      await press(tester, LogicalKeyboardKey.arrowDown);
      await press(tester, LogicalKeyboardKey.arrowDown);
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.text('Beto'), findsOneWidget);
    });

    testWidgets('with nobody allowed a tab it says who registers them', (
      tester,
    ) async {
      await checkout(tester, customers: const []);
      await press(tester, LogicalKeyboardKey.f3);
      expect(find.text(SalesStrings.tabNoCustomers), findsOneWidget);
      await press(tester, LogicalKeyboardKey.enter);
      verifyNever(() => recordSale(any()));
    });

    testWidgets('mixed, the customers and the Boleta fit the store screen '
        '(ADR-0038)', (tester) async {
      await checkout(
        tester,
        customers: [
          for (var i = 0; i < 9; i++)
            ana.copyWith(id: 'c-$i', name: 'Cliente con un nombre largo $i'),
        ],
      );
      await press(tester, LogicalKeyboardKey.f9);
      await tester.enterText(find.byType(TextFormField).at(4), '32');
      await press(tester, LogicalKeyboardKey.f4);
      expect(tester.takeException(), isNull);
    });
  });
}
