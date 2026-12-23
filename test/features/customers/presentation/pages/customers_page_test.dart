import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/cash/selling_status.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/widgets/choice_button.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/customers/constants/customers_strings.dart';
import 'package:licoreria_system/features/customers/domain/entities/customer.dart';
import 'package:licoreria_system/features/customers/domain/entities/tab_movement.dart';
import 'package:licoreria_system/features/customers/domain/usecases/record_prior_debt_usecase.dart';
import 'package:licoreria_system/features/customers/domain/usecases/record_tab_payment_usecase.dart';
import 'package:licoreria_system/features/customers/domain/usecases/save_customer_usecase.dart';
import 'package:licoreria_system/features/customers/domain/usecases/void_tab_movement_usecase.dart';
import 'package:licoreria_system/features/customers/presentation/bloc/customers_bloc.dart';
import 'package:licoreria_system/features/customers/presentation/pages/customers_page.dart';
import 'package:licoreria_system/features/customers/presentation/widgets/widgets.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/customers_fixtures.dart';
import '../../../../support/customers_mocks.dart';
import '../../../../support/user_fixtures.dart';
import '../../../../support/widget_host.dart';

/// The Clientes tab and its four dialogs — F9. A real bloc and use cases over
/// a mocked repository, so each press goes all the way to what is recorded.
void main() {
  late MockCustomersRepository repository;

  final ana = buildCustomer(
    id: 'c-ana',
    name: 'Ana',
    phone: '900 000 000',
    tabBalance: 4500,
    creditLimit: 4000,
  );
  final beto = buildCustomer(id: 'c-beto', name: 'Beto', tabEnabled: false);
  final earlierDay = SellingStatus.earlierDaySession(
    businessDay: DateTime(2026, 12, 9),
    daysBehind: 1,
  );

  setUpAll(() => registerFallbackValue(PaymentMethod.cash));

  setUp(() => repository = MockCustomersRepository());

  Future<void> pumpPage(
    WidgetTester tester, {
    CurrentUser? user,
    List<Customer>? customers,
    Stream<List<Customer>>? listed,
    List<TabMovement> movements = const [],
    SellingStatus status = const SellingStatus.open(),
    Size size = storeScreen,
  }) async {
    when(repository.watchSellingStatus).thenAnswer((_) => Stream.value(status));
    when(repository.watchCustomers)
        .thenAnswer((_) => listed ?? Stream.value(customers ?? [ana, beto]));
    when(() => repository.watchTab(any()))
        .thenAnswer((_) => Stream.value(movements));
    final who = user ?? signedInAdmin();
    final bloc = CustomersBloc(
      repository,
      SaveCustomerUseCase(repository, who),
      RecordTabPaymentUseCase(repository, who),
      RecordPriorDebtUseCase(repository, who),
      VoidTabMovementUseCase(repository, who),
      who,
    )..add(const CustomersEvent.started());
    addTearDown(bloc.close);
    await pumpHosted(
      tester,
      BlocProvider.value(value: bloc, child: const CustomersPageBody()),
      size: size,
    );
    await tester.pumpAndSettle();
  }

  Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);
  Finder confirm(String label) => find.descendant(
    of: find.byType(AlertDialog),
    matching: find.widgetWithText(FilledButton, label),
  );

  void answerPayment(Future<Result<void, AppError>> Function() answer) => when(
    () => repository.recordPayment(
      customerId: any(named: 'customerId'),
      amount: any(named: 'amount'),
      method: any(named: 'method'),
      userId: any(named: 'userId'),
    ),
  ).thenAnswer((_) => answer());

  void verifyPayment(int amount, PaymentMethod method) => verify(
    () => repository.recordPayment(
      customerId: 'c-ana',
      amount: amount,
      method: method,
      userId: 'user-admin',
    ),
  ).called(1);

  testWidgets('BR-82: lists who owes what, and warns over the limit', (
    tester,
  ) async {
    // Act
    await pumpPage(tester);

    // Assert
    expect(find.text('2 clientes · deben S/ 45.00 en total'), findsOneWidget);
    expect(find.text(CustomersStrings.chipOverLimit), findsOneWidget);
    expect(find.text(CustomersStrings.chipNoTab), findsOneWidget);
    expect(find.text('Pasó su límite de S/ 40.00'), findsOneWidget);
    expect(find.text(CustomersStrings.noHistory), findsOneWidget);
  });

  testWidgets('the arrows move through the list', (tester) async {
    await pumpPage(tester);
    await press(tester, LogicalKeyboardKey.arrowDown);
    expect(find.text(CustomersStrings.tabNotAllowed), findsOneWidget);
    // Nothing owed, nothing to take.
    expect(find.text(CustomersStrings.recordPayment), findsNothing);
  });

  testWidgets('the list follows the arrows, also after the wheel left the '
      'one picked behind', (tester) async {
    // Arrange
    await pumpPage(
      tester,
      customers: [
        for (var i = 10; i < 50; i++)
          buildCustomer(id: 'c-$i', name: 'Cliente $i'),
      ],
    );
    final picked = find.byWidgetPredicate(
      (w) => w is CustomerListRow && w.isSelected,
    );
    String name() => tester.widget<CustomerListRow>(picked).customer.name;

    // Act / Assert — past the bottom edge, one at a time.
    for (var i = 11; i < 40; i++) {
      await press(tester, LogicalKeyboardKey.arrowDown);
      expect(name(), 'Cliente $i');
      expect(isInSight(tester, picked), isTrue, reason: name());
    }

    // The wheel goes back to the top; ↑ brings the list to the one picked.
    tester
        .state<ScrollableState>(
          find.ancestor(of: picked, matching: find.byType(Scrollable)).first,
        )
        .position
        .jumpTo(0);
    await tester.pumpAndSettle();
    await press(tester, LogicalKeyboardKey.arrowUp);
    expect(name(), 'Cliente 38');
    expect(isInSight(tester, picked), isTrue);

    // And past the top edge.
    for (var i = 37; i >= 10; i--) {
      await press(tester, LogicalKeyboardKey.arrowUp);
      expect(name(), 'Cliente $i');
      expect(isInSight(tester, picked), isTrue, reason: name());
    }
  });

  testWidgets('a customer found by searching is still in sight once saved, '
      'and so is one whose new name moves them', (tester) async {
    // Arrange
    final customers = [
      for (var i = 10; i < 50; i++)
        buildCustomer(id: 'c-$i', name: 'Cliente $i'),
    ];
    final listed = StreamController<List<Customer>>()..add(customers);
    addTearDown(() => unawaited(listed.close()));
    await pumpPage(tester, listed: listed.stream);
    final picked = find.byWidgetPredicate(
      (w) => w is CustomerListRow && w.isSelected,
    );
    String name() => tester.widget<CustomerListRow>(picked).customer.name;

    // What the form sends is saved, and the list hears of it.
    Future<void> save(String newName) async {
      final saved = buildCustomer(id: 'c-45', name: newName);
      when(
        () => repository.saveCustomer(
          id: 'c-45',
          name: newName,
          phone: null,
          tabEnabled: true,
          creditLimit: 0,
          notes: null,
        ),
      ).thenAnswer((_) async {
        listed.add([
          if (newName.startsWith('A')) saved,
          for (final c in customers)
            if (c.id != 'c-45') c else if (!newName.startsWith('A')) saved,
        ]);
        return Success(saved);
      });
      await tap(tester, find.text(CustomersStrings.edit));
      await tester.enterText(field(CustomersStrings.nameLabel), newName);
      await tap(tester, confirm(CustomersStrings.save));
    }

    // Act / Assert — the search goes away and the whole list comes back.
    await tester.enterText(find.byType(TextField), '45');
    await tester.pumpAndSettle();
    await save('Cliente 45');
    expect(find.byType(CustomerListRow), findsNWidgets(40));
    expect(name(), 'Cliente 45');
    expect(isInSight(tester, picked), isTrue);

    // Act / Assert — from far down to the top.
    await save('Aníbal');
    expect(name(), 'Aníbal');
    expect(isInSight(tester, picked), isTrue);
  });

  testWidgets('BR-80, BR-113: the assistant takes payments and manages no '
      'one', (tester) async {
    await pumpPage(tester, user: signedInAssistant());
    expect(find.text(CustomersStrings.recordPayment), findsOneWidget);
    expect(find.text(CustomersStrings.create), findsNothing);
    expect(find.text(CustomersStrings.edit), findsNothing);
    expect(find.text(CustomersStrings.recordPriorDebt), findsNothing);
  });

  testWidgets('with no customers it says who registers them', (tester) async {
    await pumpPage(tester, customers: const []);
    expect(find.text(CustomersStrings.noCustomers), findsOneWidget);
    await pumpPage(tester, customers: const [], user: signedInAssistant());
    expect(find.text(CustomersStrings.noCustomersAssistant), findsOneWidget);
  });

  testWidgets('a search with no match says so', (tester) async {
    await pumpPage(tester);
    await tester.enterText(find.byType(TextField), 'zoe');
    await tester.pumpAndSettle();
    expect(find.text('Ningún cliente coincide con «zoe».'), findsOneWidget);
  });

  testWidgets('BR-80: registers a customer with a limit, by keyboard', (
    tester,
  ) async {
    // Arrange
    when(
      () => repository.saveCustomer(
        id: null,
        name: 'Carla',
        phone: null,
        tabEnabled: true,
        creditLimit: 10000,
        notes: null,
      ),
    ).thenAnswer(
      (_) async => Success(buildCustomer(id: 'c-carla', name: 'Carla')),
    );
    await pumpPage(tester);
    await tester.enterText(find.byType(TextField), 'ana');

    // Act
    await tap(tester, find.text(CustomersStrings.create));
    await press(tester, LogicalKeyboardKey.enter);
    expect(find.text(CustomersStrings.nameRequired), findsOneWidget);
    await tester.enterText(field(CustomersStrings.nameLabel), 'Carla');
    await tester.enterText(field(CustomersStrings.limitLabel), '100');
    await press(tester, LogicalKeyboardKey.enter);

    // Assert — and the search is cleared, so she sees who she saved.
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Datos de Carla guardados.'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
  });

  testWidgets('BR-80: editing starts from what there is; off, no limit is '
      'asked for and the one there was is kept', (tester) async {
    // Arrange
    when(
      () => repository.saveCustomer(
        id: 'c-ana',
        name: 'Ana',
        phone: '900 000 000',
        tabEnabled: false,
        creditLimit: 4000,
        notes: null,
      ),
    ).thenAnswer((_) async => Success(ana));
    await pumpPage(tester);

    // Act
    await tap(tester, find.text(CustomersStrings.edit));
    expect(find.text('40.00'), findsOneWidget);
    await tap(tester, find.byType(Switch));
    expect(field(CustomersStrings.limitLabel), findsNothing);
    await tap(tester, confirm(CustomersStrings.save));

    // Assert
    expect(find.text('Datos de Ana guardados.'), findsOneWidget);

    // Act: on leaving the tab, it has been read.
    await setTabShown(tester, shown: false);
    await setTabShown(tester, shown: true);

    // Assert
    expect(find.text('Datos de Ana guardados.'), findsNothing);
  });

  testWidgets('BR-80: Enter on the tab switch turns it off, instead of saving '
      'with the tab still on', (tester) async {
    // Arrange
    await pumpPage(tester);
    await tap(tester, find.text(CustomersStrings.edit));

    // Act — name, phone, note, switch.
    for (var i = 0; i < 3; i++) {
      await press(tester, LogicalKeyboardKey.tab);
    }
    await press(tester, LogicalKeyboardKey.enter);

    // Assert
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    verifyNever(
      () => repository.saveCustomer(
        id: any(named: 'id'),
        name: any(named: 'name'),
        phone: any(named: 'phone'),
        tabEnabled: any(named: 'tabEnabled'),
        creditLimit: any(named: 'creditLimit'),
        notes: any(named: 'notes'),
      ),
    );
  });

  for (final (typed, kept, what) in [
    ('1.526', 4000, 'one that cannot be read keeps the one there was'),
    ('', 0, 'an emptied one is no limit'),
  ]) {
    testWidgets('BR-82: hiding the limit with the tab off, $what', (
      tester,
    ) async {
      // Arrange
      when(
        () => repository.saveCustomer(
          id: any(named: 'id'),
          name: any(named: 'name'),
          phone: any(named: 'phone'),
          tabEnabled: any(named: 'tabEnabled'),
          creditLimit: any(named: 'creditLimit'),
          notes: any(named: 'notes'),
        ),
      ).thenAnswer((_) async => Success(ana));
      await pumpPage(tester);
      await tap(tester, find.text(CustomersStrings.edit));
      await tester.enterText(field(CustomersStrings.limitLabel), typed);

      // Act
      await tap(tester, find.byType(Switch));
      await tap(tester, confirm(CustomersStrings.save));

      // Assert
      verify(
        () => repository.saveCustomer(
          id: 'c-ana',
          name: 'Ana',
          phone: '900 000 000',
          tabEnabled: false,
          creditLimit: kept,
          notes: null,
        ),
      ).called(1);
    });
  }

  testWidgets('BR-82: says what the limit means as she types it, and that '
      'there is none while it is empty or zero', (tester) async {
    // Arrange
    await pumpPage(tester);
    await tap(tester, find.text(CustomersStrings.create));

    // Assert
    expect(find.text(CustomersStrings.noLimitNote), findsOneWidget);

    // Act / Assert
    Future<void> type(String text) async {
      await tester.enterText(field(CustomersStrings.limitLabel), text);
      await tester.pumpAndSettle();
    }

    await type('50');
    expect(
      find.text('Si debe más de S/ 50.00, el sistema avisa pero deja fiar.'),
      findsOneWidget,
    );
    await type('0.00');
    expect(find.text(CustomersStrings.noLimitNote), findsOneWidget);
    await type('5..');
    expect(find.text(CustomersStrings.noLimitNote), findsNothing);
    expect(find.textContaining('Si debe más de'), findsNothing);
  });

  testWidgets('BR-80: an earlier debt waits for the tab to be allowed, and '
      'says so to whoever can allow it', (tester) async {
    // Arrange
    await pumpPage(tester);
    OutlinedButton priorDebt() => tester.widget(
      find.widgetWithText(OutlinedButton, CustomersStrings.recordPriorDebt),
    );
    expect(priorDebt().enabled, isTrue);

    // Act
    await tap(tester, find.text('Beto'));

    // Assert
    expect(priorDebt().enabled, isFalse);
    expect(find.text('No tiene fiado permitido.'), findsOneWidget);
    expect(find.text(CustomersStrings.noLimit), findsNothing);
    expect(find.text(CustomersStrings.priorDebtNeedsTab), findsOneWidget);
  });

  testWidgets('BR-83: takes all of it by Yape', (tester) async {
    // Arrange
    answerPayment(() async => const Success(null));
    await pumpPage(tester);

    // Act
    await tap(tester, find.text(CustomersStrings.recordPayment));
    await tap(tester, find.text('Todo: S/ 45.00'));
    await tap(tester, find.widgetWithText(ChoiceButton, 'Yape'));
    await tap(tester, confirm(CustomersStrings.paymentConfirm));

    // Assert
    verifyPayment(4500, PaymentMethod.yape);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Pago de S/ 45.00 de Ana registrado.'), findsOneWidget);
  });

  testWidgets('Enter on a method picks it, instead of recording the payment '
      'in cash', (tester) async {
    // Arrange
    answerPayment(() async => const Success(null));
    await pumpPage(tester);
    await tap(tester, find.text(CustomersStrings.recordPayment));
    await tester.enterText(field(CustomersStrings.amountLabel), '20');

    // Act — amount, "Todo", Efectivo, Yape.
    for (var i = 0; i < 3; i++) {
      await press(tester, LogicalKeyboardKey.tab);
    }
    await press(tester, LogicalKeyboardKey.enter);

    // Assert
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(
      tester
          .widget<ChoiceButton>(find.widgetWithText(ChoiceButton, 'Yape'))
          .isSelected,
      isTrue,
    );
    await tap(tester, confirm(CustomersStrings.paymentConfirm));
    verifyPayment(2000, PaymentMethod.yape);
  });

  testWidgets('BR-83: more than they owe is refused under its field', (
    tester,
  ) async {
    await pumpPage(tester);
    await tap(tester, find.text(CustomersStrings.recordPayment));
    await tester.enterText(field(CustomersStrings.amountLabel), '50');
    await press(tester, LogicalKeyboardKey.enter);
    expect(
      find.text('Solo debe S/ 45.00: no se puede cobrar más.'),
      findsOneWidget,
    );
    verifyNever(
      () => repository.recordPayment(
        customerId: any(named: 'customerId'),
        amount: any(named: 'amount'),
        method: any(named: 'method'),
        userId: any(named: 'userId'),
      ),
    );
  });

  testWidgets('BR-20: a refusal stays in the dialog with what she typed, and '
      'not on the screen behind', (tester) async {
    // Arrange
    final answer = Completer<Result<void, AppError>>();
    answerPayment(() => answer.future);
    await pumpPage(tester);
    await tap(tester, find.text(CustomersStrings.recordPayment));
    await tester.enterText(field(CustomersStrings.amountLabel), '20');

    // Act — while it saves, Esc does not lose the answer.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(confirm(CustomersStrings.saving), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    answer.complete(
      const Error(
        AppError.business(
          message: CustomersStrings.noOpenSession,
          code: 'BR-20',
          context: 'recordPayment',
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Assert
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text(CustomersStrings.noOpenSession),
      ),
      findsOneWidget,
    );
    expect(find.text(CustomersStrings.noOpenSession), findsOneWidget);
    expect(find.text('20'), findsOneWidget);
  });

  testWidgets('a question opened over a dialog while it saves stays, and the '
      'dialog closes itself', (tester) async {
    // Arrange
    final answer = Completer<Result<void, AppError>>();
    answerPayment(() => answer.future);
    await pumpPage(tester);
    await tap(tester, find.text(CustomersStrings.recordPayment));
    await tester.enterText(field(CustomersStrings.amountLabel), '20');
    await press(tester, LogicalKeyboardKey.enter);

    // Act, Assert
    await expectClosesUnderQuestion(
      tester,
      dialog: find.byType(AlertDialog),
      answerSave: () => answer.complete(const Success(null)),
    );
  });

  testWidgets('BR-84: records what was owed before, with where it comes '
      'from', (tester) async {
    // Arrange
    when(
      () => repository.recordPriorDebt(
        customerId: 'c-ana',
        amount: 3000,
        notes: 'Cuaderno',
        userId: 'user-admin',
      ),
    ).thenAnswer((_) async => const Success(null));
    await pumpPage(tester);

    // Act
    await tap(tester, find.text(CustomersStrings.recordPriorDebt));
    await tester.enterText(field(CustomersStrings.amountLabel), '30');
    await press(tester, LogicalKeyboardKey.enter);
    expect(find.text(CustomersStrings.noteRequired), findsOneWidget);
    await tester.enterText(
      field(CustomersStrings.priorDebtNoteLabel),
      'Cuaderno',
    );
    await press(tester, LogicalKeyboardKey.enter);

    // Assert
    expect(
      find.text('Deuda anterior de S/ 30.00 anotada a Ana.'),
      findsOneWidget,
    );
  });

  testWidgets('BR-83: "Anular" shows only on what may be voided, and a voided '
      'one says who and why', (tester) async {
    await pumpPage(
      tester,
      movements: [
        buildTabPayment(id: 'p-1'),
        buildTabPayment(id: 'p-2', isOfOpenSession: false),
        buildTabPayment(id: 'p-3', voidReason: 'Error'),
        buildTabCharge(),
        buildTabCharge(id: 'c-2', receiptNumber: null, notes: 'Cuaderno'),
      ],
      // Every row is built at once.
      size: const Size(1366, 1400),
    );
    expect(find.byType(TabMovementRow), findsNWidgets(5));
    expect(find.text(CustomersStrings.voidAction), findsNWidgets(2));
    expect(find.text('Anulado por Rosa: Error'), findsOneWidget);
    expect(find.text('Cuaderno'), findsOneWidget);
  });

  testWidgets('BR-76: with an earlier day still open, a payment says why it '
      'cannot be voided instead of offering it', (tester) async {
    await pumpPage(
      tester,
      status: earlierDay,
      movements: [
        buildTabPayment(id: 'p-1'),
        buildTabPayment(id: 'p-2', voidReason: 'Error'),
        // At any time: it is of no session (BR-84).
        buildTabCharge(receiptNumber: null, notes: 'Cuaderno'),
      ],
      size: const Size(1366, 1400),
    );
    expect(find.text(CustomersStrings.voidPaymentEarlierDay), findsOneWidget);
    expect(find.text(CustomersStrings.voidAction), findsOneWidget);
  });

  test('BR-76: the text says it can no longer be voided, not to close', () {
    // Closing the session does not help: its payments are not voided either.
    expect(
      CustomersStrings.voidPaymentEarlierDay.toLowerCase(),
      isNot(contains('ciérrala')),
    );
    expect(CustomersStrings.voidPaymentEarlierDay, contains('ya no se puede'));
  });

  testWidgets('BR-76, BR-110: the assistant is not told to close it for a '
      'payment that is not theirs to void', (tester) async {
    await pumpPage(
      tester,
      user: signedInAssistant(),
      status: earlierDay,
      movements: [buildTabPayment()],
    );
    expect(find.text(CustomersStrings.voidPaymentEarlierDay), findsNothing);
    expect(find.text(CustomersStrings.voidAction), findsNothing);
  });

  for (final (what, status, reason) in [
    (
      'BR-20: with no session open',
      const SellingStatus.noOpenSession(),
      CustomersStrings.noOpenSession,
    ),
    (
      'BR-76: with an earlier day still open',
      earlierDay,
      CustomersStrings.earlierDaySession,
    ),
  ]) {
    testWidgets('$what, "Cobrar fiado" is off and says why', (tester) async {
      await pumpPage(tester, status: status);
      final button = find.widgetWithText(
        FilledButton,
        CustomersStrings.recordPayment,
      );
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
      expect(find.text(reason), findsOneWidget);

      // Beto owes nothing: there is no button to explain.
      await press(tester, LogicalKeyboardKey.arrowDown);
      expect(button, findsNothing);
      expect(find.text(reason), findsNothing);
    });
  }

  testWidgets('a movement says its date as the receipt does, the day first', (
    tester,
  ) async {
    await pumpPage(tester, movements: [buildTabPayment()]);
    expect(find.textContaining('10/12/2026'), findsOneWidget);
  });

  testWidgets('BR-77: voiding a payment says what to give back; when the '
      'drawer is short it asks, and the next press goes ahead', (tester) async {
    // Arrange
    Future<Result<void, AppError>> voided({required bool allowOverdraw}) =>
        repository.voidMovement(
          movementId: 'payment-1',
          reason: 'Era otro',
          userId: 'user-admin',
          mayVoidOthers: true,
          mayManageCustomers: true,
          allowOverdraw: allowOverdraw,
        );
    when(() => voided(allowOverdraw: false)).thenAnswer(
      (_) async => Error(
        AppError.business(
          message: AppStrings.replace(CustomersStrings.voidOverdraw, {
            'expected': 'S/ 5.00',
          }),
          code: 'BR-77',
          context: 'voidMovement',
        ),
      ),
    );
    when(() => voided(allowOverdraw: true))
        .thenAnswer((_) async => const Success(null));
    await pumpPage(tester, movements: [buildTabPayment()]);

    // Act
    await tap(tester, find.text(CustomersStrings.voidAction));
    final giveBack = find.text(
      'Si el cliente quiere su dinero, devuélvele S/ 10.00 de la caja. '
      'Si solo lo registraste mal (cliente, monto o forma de pago), no '
      'devuelvas nada y registra el pago correcto.',
    );
    expect(giveBack, findsOneWidget);
    await tester.enterText(field(CustomersStrings.reasonLabel), 'Era otro');
    await press(tester, LogicalKeyboardKey.enter);
    expect(giveBack, findsOneWidget);
    expect(
      find.text(
        'Según el sistema hay S/ 5.00 en caja, menos que este pago. Si '
        'devuelves el dinero, la diferencia saldrá en el arqueo. ¿Anular '
        'igual?',
      ),
      findsOneWidget,
    );
    await tap(tester, confirm(CustomersStrings.voidAnyway));

    // Assert
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text(CustomersStrings.voided), findsOneWidget);
  });

  testWidgets('BR-83: voiding a payment by another method says to give it back '
      'outside the system, or nothing if it was recorded wrong', (
    tester,
  ) async {
    await pumpPage(
      tester,
      movements: [buildTabPayment(method: PaymentMethod.yape)],
    );
    await tap(tester, find.text(CustomersStrings.voidAction));
    expect(
      find.text(
        'Si el cliente quiere su dinero, devuélvele S/ 10.00 por Yape, fuera '
        'del sistema. Si solo lo registraste mal (cliente, monto o forma de '
        'pago), no devuelvas nada y registra el pago correcto.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('BR-84: voiding a prior debt says it is no longer owed', (
    tester,
  ) async {
    await pumpPage(
      tester,
      movements: [buildTabCharge(receiptNumber: null, notes: 'Cuaderno')],
    );
    await tap(tester, find.text(CustomersStrings.voidAction));
    expect(find.text(CustomersStrings.voidPriorDebtTitle), findsOneWidget);
    expect(find.text('Ana pasa a deber S/ 13.00.'), findsOneWidget);
    expect(find.textContaining('devuélvele'), findsNothing);
  });

  testWidgets('ADR-0038: the page and its tallest dialog fit the store '
      'screen', (tester) async {
    await pumpPage(
      tester,
      movements: [for (var i = 0; i < 12; i++) buildTabCharge(id: 'c-$i')],
    );
    await tap(tester, find.text(CustomersStrings.create));
    await press(tester, LogicalKeyboardKey.enter);
    expect(tester.takeException(), isNull);
  });
}
