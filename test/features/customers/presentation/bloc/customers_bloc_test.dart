import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/cash/selling_status.dart';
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
import 'package:mocktail/mocktail.dart';

import '../../../../support/customers_fixtures.dart';
import '../../../../support/customers_mocks.dart';
import '../../../../support/user_fixtures.dart';

/// The Clientes tab's bloc over the real use cases and a mocked repository.
void main() {
  late MockCustomersRepository repository;
  late StreamController<List<Customer>> customers;
  late Map<String, StreamController<List<TabMovement>>> tabs;

  /// What reading the session afresh says.
  late SellingStatus status;

  final ana = buildCustomer(id: 'c-ana', name: 'Ana', tabBalance: 4500);
  final beto = buildCustomer(id: 'c-beto', name: 'Beto', tabBalance: -300);
  final carla = buildCustomer(id: 'c-carla', name: 'Carla', tabBalance: 2000);

  setUpAll(() => registerFallbackValue(PaymentMethod.cash));

  setUp(() {
    repository = MockCustomersRepository();
    customers = StreamController();
    tabs = {};
    when(repository.watchCustomers).thenAnswer((_) => customers.stream);
    status = const SellingStatus.open();
    when(repository.watchSellingStatus).thenAnswer((_) => Stream.value(status));
    when(() => repository.watchTab(any())).thenAnswer((call) {
      final id = call.positionalArguments.single as String;
      return (tabs[id] = StreamController()).stream;
    });
  });

  CustomersBloc build([CurrentUser? user]) {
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
    return bloc;
  }

  Future<CustomersBloc> listing([CurrentUser? user]) async {
    final bloc = build(user);
    await pumpEventQueue();
    customers.add([ana, beto, carla]);
    await pumpEventQueue();
    return bloc;
  }

  CustomersReady ready(CustomersBloc bloc) => bloc.state as CustomersReady;

  void answerPayment(Result<void, AppError> result) => when(
    () => repository.recordPayment(
      customerId: any(named: 'customerId'),
      amount: any(named: 'amount'),
      method: any(named: 'method'),
      userId: any(named: 'userId'),
    ),
  ).thenAnswer((_) async => result);

  void answerVoid(Result<void, AppError> result) => when(
    () => repository.voidMovement(
      movementId: any(named: 'movementId'),
      reason: any(named: 'reason'),
      userId: any(named: 'userId'),
      mayVoidOthers: any(named: 'mayVoidOthers'),
      mayManageCustomers: any(named: 'mayManageCustomers'),
      allowOverdraw: any(named: 'allowOverdraw'),
    ),
  ).thenAnswer((_) async => result);

  test('should list the customers, show the first and read their '
      'history', () async {
    // Act
    final bloc = await listing();
    tabs['c-ana']!.add([buildTabCharge()]);
    await pumpEventQueue();

    // Assert
    final state = ready(bloc);
    expect(state.selected, ana);
    expect(state.movements, [buildTabCharge()]);
    // What Beto has in his favour is not taken off what the others owe.
    expect(state.totalOwed, 6500);
  });

  test('the arrows move, stop at the ends, and the history follows', () async {
    // Arrange
    final bloc = await listing();
    tabs['c-ana']!.add([buildTabCharge()]);
    await pumpEventQueue();

    // Act
    bloc
      ..add(const CustomersEvent.selectionMoved(-1))
      ..add(const CustomersEvent.selectionMoved(1));
    await pumpEventQueue();

    // Assert — none of Ana's is shown under Beto, not even for a moment.
    expect(ready(bloc).selected, beto);
    expect(ready(bloc).movements, isNull);
    expect(tabs['c-ana']!.hasListener, isFalse);

    // Act
    tabs['c-beto']!.add([buildTabPayment()]);
    await pumpEventQueue();

    // Assert
    expect(ready(bloc).movements, [buildTabPayment()]);
  });

  test('searching shows the first that matches, whatever was picked', () async {
    // Arrange
    final bloc = await listing();
    bloc.add(const CustomersEvent.customerSelected('c-beto'));

    // Act
    bloc.add(const CustomersEvent.queryChanged('car'));
    await pumpEventQueue();

    // Assert
    expect(ready(bloc).visibleCustomers, [carla]);
    expect(ready(bloc).selected, carla);
  });

  test('a customer whose balance changes keeps the place and the '
      'history', () async {
    // Arrange
    final bloc = await listing();
    bloc.add(const CustomersEvent.customerSelected('c-beto'));
    await pumpEventQueue();
    tabs['c-beto']!.add([buildTabPayment()]);
    await pumpEventQueue();

    // Act
    customers.add([ana, beto.copyWith(tabBalance: 0), carla]);
    await pumpEventQueue();

    // Assert
    expect(ready(bloc).selected, beto.copyWith(tabBalance: 0));
    expect(ready(bloc).movements, [buildTabPayment()]);
    verify(() => repository.watchTab('c-beto')).called(1);
  });

  test('BR-80, BR-113: the assistant sees everyone and manages no '
      'one', () async {
    final bloc = await listing(signedInAssistant());
    final state = ready(bloc);
    expect(state.customers, hasLength(3));
    expect(state.mayManage, isFalse);
    expect(state.canVoid(buildTabPayment(userId: 'user-assistant')), isTrue);
    expect(state.canVoid(buildTabPayment()), isFalse);
  });

  test('saving a new customer shows it, whatever was searched', () async {
    // Arrange
    final bloc = await listing();
    final dora = buildCustomer(id: 'c-dora', name: 'Dora');
    when(
      () => repository.saveCustomer(
        id: null,
        name: 'Dora',
        phone: null,
        tabEnabled: true,
        creditLimit: 0,
        notes: null,
      ),
    ).thenAnswer((_) async => Success(dora));
    bloc.add(const CustomersEvent.queryChanged('ana'));

    // Act
    bloc.add(
      const CustomersEvent.customerSubmitted(
        id: null,
        name: 'Dora',
        phone: '',
        tabEnabled: true,
        creditLimit: 0,
        notes: '',
      ),
    );
    await pumpEventQueue();
    customers.add([ana, beto, carla, dora]);
    await pumpEventQueue();

    // Assert
    final state = ready(bloc);
    expect(state.query, isEmpty);
    expect(state.selected, dora);
    expect(state.notice, 'Datos de Dora guardados.');
    expect(state.isSaving, isFalse);
  });

  test('BR-83: a payment recorded says so, until the next action', () async {
    // Arrange
    answerPayment(const Success(null));
    final bloc = await listing();

    // Act
    bloc.add(
      CustomersEvent.paymentSubmitted(
        customer: ana,
        amount: 2000,
        method: PaymentMethod.yape,
      ),
    );
    await pumpEventQueue();

    // Assert
    expect(ready(bloc).notice, 'Pago de S/ 20.00 de Ana registrado.');
    bloc.add(const CustomersEvent.selectionMoved(1));
    await pumpEventQueue();
    expect(ready(bloc).notice, isNull);
  });

  test('a refusal says why and can be dismissed', () async {
    // Arrange
    answerPayment(
      const Error(
        AppError.business(message: 'No hay caja', code: 'BR-20', context: 'x'),
      ),
    );
    final bloc = await listing();

    // Act
    bloc.add(
      CustomersEvent.paymentSubmitted(
        customer: ana,
        amount: 2000,
        method: PaymentMethod.cash,
      ),
    );
    await pumpEventQueue();

    // Assert
    expect(ready(bloc).errorMessage, 'No hay caja');
    expect(ready(bloc).mayConfirmOverdraw, isFalse);
    bloc.add(const CustomersEvent.messageDismissed());
    await pumpEventQueue();
    expect(ready(bloc).errorMessage, isNull);
  });

  for (final (code, changed) in [
    ('BR-20', const SellingStatus.noOpenSession()),
    (
      'BR-76',
      SellingStatus.earlierDaySession(
        businessDay: DateTime(2026, 12, 9),
        daysBehind: 1,
      ),
    ),
  ]) {
    test('$code: a void or a payment refused because the session changed '
        'under the screen reads it again', () async {
      // Arrange — the day turned with the screen open.
      final refused = Error<void, AppError>(
        AppError.business(message: 'No', code: code, context: 'x'),
      );
      answerVoid(refused);
      answerPayment(refused);
      for (final event in [
        const CustomersEvent.voidSubmitted(
          movementId: 'payment-1',
          reason: 'Error',
          allowOverdraw: false,
        ),
        CustomersEvent.paymentSubmitted(
          customer: ana,
          amount: 2000,
          method: PaymentMethod.cash,
        ),
      ]) {
        status = const SellingStatus.open();
        final bloc = await listing();
        expect(ready(bloc).sellingStatus, const SellingStatus.open());
        status = changed;

        // Act
        bloc.add(event);
        await pumpEventQueue();

        // Assert
        expect(ready(bloc).sellingStatus, changed);
        await bloc.close();
        customers = StreamController();
      }
    });
  }

  test('BR-77: a void the drawer cannot cover can be confirmed', () async {
    // Arrange
    answerVoid(
      const Error(
        AppError.business(message: '¿Igual?', code: 'BR-77', context: 'x'),
      ),
    );
    final bloc = await listing();

    // Act
    bloc.add(
      const CustomersEvent.voidSubmitted(
        movementId: 'payment-1',
        reason: 'Error',
        allowOverdraw: false,
      ),
    );
    await pumpEventQueue();

    // Assert
    expect(ready(bloc).errorMessage, '¿Igual?');
    expect(ready(bloc).mayConfirmOverdraw, isTrue);
  });

  test('a second command while one saves is dropped', () async {
    // Arrange
    final answer = Completer<Result<void, AppError>>();
    when(
      () => repository.recordPriorDebt(
        customerId: any(named: 'customerId'),
        amount: any(named: 'amount'),
        notes: any(named: 'notes'),
        userId: any(named: 'userId'),
      ),
    ).thenAnswer((_) => answer.future);
    final bloc = await listing();
    final event = CustomersEvent.priorDebtSubmitted(
      customer: ana,
      amount: 2000,
      notes: 'Cuaderno',
    );

    // Act
    bloc
      ..add(event)
      ..add(event);
    await pumpEventQueue();
    expect(ready(bloc).isSaving, isTrue);
    answer.complete(const Success(null));
    await pumpEventQueue();

    // Assert
    expect(ready(bloc).notice, 'Deuda anterior de S/ 20.00 anotada a Ana.');
    verify(
      () => repository.recordPriorDebt(
        customerId: 'c-ana',
        amount: 2000,
        notes: 'Cuaderno',
        userId: 'user-admin',
      ),
    ).called(1);
  });

  test('a read that fails says so, before and after there is '
      'something', () async {
    // Arrange
    final bloc = build();
    await pumpEventQueue();

    // Act / Assert
    customers.addError(Exception('disk'));
    await pumpEventQueue();
    expect(bloc.state, const CustomersFailed(CustomersStrings.loadFailed));
    customers.add([ana]);
    await pumpEventQueue();
    tabs['c-ana']!.addError(Exception('disk'));
    await pumpEventQueue();
    expect(ready(bloc).errorMessage, CustomersStrings.loadFailed);
  });

  test('a session that cannot be read says so', () async {
    when(repository.watchSellingStatus)
        .thenAnswer((_) => Stream.error(Exception('disk')));
    final bloc = build();
    await pumpEventQueue();
    expect(bloc.state, const CustomersFailed(CustomersStrings.loadFailed));
  });

  test('a session that cannot be read still says so once the customers '
      'arrive', () async {
    // Arrange
    when(repository.watchSellingStatus)
        .thenAnswer((_) => Stream.error(Exception('disk')));

    // Act
    final bloc = await listing();

    // Assert
    expect(ready(bloc).customers, hasLength(3));
    expect(ready(bloc).errorMessage, CustomersStrings.loadFailed);
  });

  test('a session that cannot be read still says so when there are no '
      'customers', () async {
    // Arrange
    when(repository.watchSellingStatus)
        .thenAnswer((_) => Stream.error(Exception('disk')));
    final bloc = build();
    await pumpEventQueue();

    // Act
    customers.add([]);
    await pumpEventQueue();

    // Assert
    expect(ready(bloc).customers, isEmpty);
    expect(ready(bloc).errorMessage, CustomersStrings.loadFailed);
  });

  test('BR-76: showing another customer reads again whether the day has '
      'turned', () async {
    // Arrange — nothing is written when the clock passes the cutoff, so the
    // stream alone does not say it.
    final bloc = await listing();
    expect(ready(bloc).whyNoPayment, isNull);
    status = SellingStatus.earlierDaySession(
      businessDay: DateTime(2026, 12, 11),
      daysBehind: 1,
    );

    // Act
    bloc.add(const CustomersEvent.selectionMoved(1));
    await pumpEventQueue();

    // Assert
    expect(ready(bloc).selected, beto);
    expect(ready(bloc).whyNoPayment, CustomersStrings.earlierDaySession);
  });
}
