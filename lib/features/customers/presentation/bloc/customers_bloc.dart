import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/permission.dart';
import 'package:licoreria_system/core/cash/selling_status.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/core/utils/search_text.dart';
import 'package:licoreria_system/features/customers/constants/customers_strings.dart';
import 'package:licoreria_system/features/customers/domain/entities/customer.dart';
import 'package:licoreria_system/features/customers/domain/entities/tab_movement.dart';
import 'package:licoreria_system/features/customers/domain/repositories/customers_repository.dart';
import 'package:licoreria_system/features/customers/domain/usecases/record_prior_debt_usecase.dart';
import 'package:licoreria_system/features/customers/domain/usecases/record_tab_payment_usecase.dart';
import 'package:licoreria_system/features/customers/domain/usecases/save_customer_usecase.dart';
import 'package:licoreria_system/features/customers/domain/usecases/void_tab_movement_usecase.dart';

part 'customers_bloc.freezed.dart';
part 'customers_event.dart';
part 'customers_state.dart';

/// The Clientes tab — F9: the customers, what each one owes, the history of
/// the one shown, and the four commands on it.
///
/// Both lists come from streams (ADR-0022): a sale on the tab at the counter
/// moves the balance here with no reload. The history follows whoever the
/// detail shows.
@injectable
class CustomersBloc extends Bloc<CustomersEvent, CustomersState> {
  CustomersBloc(
    this._repository,
    this._saveCustomer,
    this._recordPayment,
    this._recordPriorDebt,
    this._voidMovement,
    this._currentUser,
  ) : super(const CustomersState.loading()) {
    on<CustomersStarted>(_onStarted);
    on<CustomersUpdated>(_onCustomersUpdated);
    on<CustomersTabUpdated>(_onTabUpdated);
    on<CustomersSellingStatusUpdated>(_onSellingStatusUpdated);
    on<CustomersLoadFailed>(_onLoadFailed);
    on<CustomersQueryChanged>(_onQueryChanged);
    on<CustomersCustomerSelected>(_onCustomerSelected);
    on<CustomersSelectionMoved>(_onSelectionMoved);
    on<CustomersCustomerSubmitted>(_onCustomerSubmitted);
    on<CustomersPaymentSubmitted>(_onPaymentSubmitted);
    on<CustomersPriorDebtSubmitted>(_onPriorDebtSubmitted);
    on<CustomersVoidSubmitted>(_onVoidSubmitted);
    on<CustomersMessageDismissed>(_onMessageDismissed);
  }

  final CustomersRepository _repository;
  final SaveCustomerUseCase _saveCustomer;
  final RecordTabPaymentUseCase _recordPayment;
  final RecordPriorDebtUseCase _recordPriorDebt;
  final VoidTabMovementUseCase _voidMovement;
  final CurrentUser _currentUser;

  StreamSubscription<List<Customer>>? _customers;
  StreamSubscription<List<TabMovement>>? _tab;
  StreamSubscription<SellingStatus>? _session;

  /// The last status read, kept while the customers have not arrived yet: the
  /// stream does not say it again until a table changes.
  SellingStatus? _status;

  /// Whose history [_tab] reads.
  String? _watchedId;

  Future<void> _onStarted(
    CustomersStarted event,
    Emitter<CustomersState> emit,
  ) async {
    await _customers?.cancel();
    // A failed read is shown, not swallowed (D6.4's lesson).
    _customers = _repository.watchCustomers().listen(
      (customers) => add(CustomersEvent.customersUpdated(customers)),
      onError: (Object _) => add(const CustomersEvent.loadFailed()),
    );
    _watchSellingStatus();
  }

  /// (Re)subscribes to the session: the first emission reads it afresh.
  void _watchSellingStatus() {
    unawaited(_session?.cancel());
    _session = _repository.watchSellingStatus().listen(
      (status) => add(CustomersEvent.sellingStatusUpdated(status)),
      onError: (Object _) => add(const CustomersEvent.loadFailed()),
    );
  }

  void _onSellingStatusUpdated(
    CustomersSellingStatusUpdated event,
    Emitter<CustomersState> emit,
  ) {
    _status = event.status;
    _update(emit, (s) => s.copyWith(sellingStatus: event.status));
  }

  void _onCustomersUpdated(
    CustomersUpdated event,
    Emitter<CustomersState> emit,
  ) {
    final current = state;
    _show(
      emit,
      current is CustomersReady
          ? current.copyWith(customers: event.customers)
          : CustomersState.ready(
              customers: event.customers,
              userId: _currentUser.value?.id,
              mayManage: _currentUser.can(Permission.manageCustomers),
              mayVoidOthers: _currentUser.can(Permission.voidOthersTabPayments),
              sellingStatus: _status,
            ) as CustomersReady,
    );
    // With nobody to show, [_show] does not read the session again, and what
    // failed before there was a list would be lost.
    if (current is CustomersFailed && _watchedId == null) _watchSellingStatus();
  }

  void _onTabUpdated(CustomersTabUpdated event, Emitter<CustomersState> emit) {
    // Queued before she moved to another customer: not theirs.
    if (event.customerId != _watchedId) return;
    _update(emit, (s) => s.copyWith(movements: event.movements));
  }

  void _onLoadFailed(CustomersLoadFailed event, Emitter<CustomersState> emit) {
    final current = state;
    emit(
      current is CustomersReady
          ? current.copyWith(errorMessage: CustomersStrings.loadFailed)
          : const CustomersState.failed(CustomersStrings.loadFailed),
    );
  }

  void _onQueryChanged(
    CustomersQueryChanged event,
    Emitter<CustomersState> emit,
  ) => _update(emit, (s) => s.copyWith(query: event.query, selectedId: null));

  void _onCustomerSelected(
    CustomersCustomerSelected event,
    Emitter<CustomersState> emit,
  ) => _update(
    emit,
    (s) => s.copyWith(
      selectedId: event.customerId,
      errorMessage: null,
      notice: null,
    ),
  );

  void _onSelectionMoved(
    CustomersSelectionMoved event,
    Emitter<CustomersState> emit,
  ) => _update(emit, (s) {
    final visible = s.visibleCustomers;
    final selected = s.selected;
    if (selected == null) return s;
    final index = (visible.indexOf(selected) + event.delta).clamp(
      0,
      visible.length - 1,
    );
    return s.copyWith(
      selectedId: visible[index].id,
      errorMessage: null,
      notice: null,
    );
  });

  Future<void> _onCustomerSubmitted(
    CustomersCustomerSubmitted event,
    Emitter<CustomersState> emit,
  ) => _run(
    emit,
    () => _saveCustomer(
      SaveCustomerParams(
        id: event.id,
        name: event.name,
        phone: event.phone,
        tabEnabled: event.tabEnabled,
        creditLimit: event.creditLimit,
        notes: event.notes,
      ),
    ),
    notice: AppStrings.replace(CustomersStrings.saved, {
      'name': event.name.trim(),
    }),
    // The one just saved is the one she goes on with.
    onSuccess: (s, customer) => s.copyWith(query: '', selectedId: customer.id),
  );

  Future<void> _onPaymentSubmitted(
    CustomersPaymentSubmitted event,
    Emitter<CustomersState> emit,
  ) => _run(
    emit,
    () => _recordPayment(
      RecordTabPaymentParams(
        customerId: event.customer.id,
        amount: event.amount,
        method: event.method,
      ),
    ),
    notice: AppStrings.replace(CustomersStrings.paymentRecorded, {
      'amount': Money.format(event.amount),
      'name': event.customer.name,
    }),
  );

  Future<void> _onPriorDebtSubmitted(
    CustomersPriorDebtSubmitted event,
    Emitter<CustomersState> emit,
  ) => _run(
    emit,
    () => _recordPriorDebt(
      RecordPriorDebtParams(
        customerId: event.customer.id,
        amount: event.amount,
        notes: event.notes,
      ),
    ),
    notice: AppStrings.replace(CustomersStrings.priorDebtRecorded, {
      'amount': Money.format(event.amount),
      'name': event.customer.name,
    }),
  );

  Future<void> _onVoidSubmitted(
    CustomersVoidSubmitted event,
    Emitter<CustomersState> emit,
  ) => _run(
    emit,
    () => _voidMovement(
      VoidTabMovementParams(
        movementId: event.movementId,
        reason: event.reason,
        allowOverdraw: event.allowOverdraw,
      ),
    ),
    notice: CustomersStrings.voided,
  );

  void _onMessageDismissed(
    CustomersMessageDismissed event,
    Emitter<CustomersState> emit,
  ) => _update(
    emit,
    (s) =>
        s.copyWith(errorMessage: null, mayConfirmOverdraw: false, notice: null),
  );

  /// Runs a command once at a time, and reports it.
  Future<void> _run<T>(
    Emitter<CustomersState> emit,
    Future<Result<T, AppError>> Function() command, {
    required String notice,
    CustomersReady Function(CustomersReady, T)? onSuccess,
  }) async {
    final before = state;
    if (before is! CustomersReady || before.isSaving) return;
    emit(
      before.copyWith(
        isSaving: true,
        errorMessage: null,
        mayConfirmOverdraw: false,
        notice: null,
      ),
    );
    final result = await command();
    // The session changed under the screen, and the clock is not a table the
    // stream follows: read it again, so the buttons say why (as the sales do).
    if (result case Error(error: AppError(code: 'BR-20' || 'BR-76'))) {
      _watchSellingStatus();
    }
    _update(
      emit,
      (s) => switch (result) {
        Success(:final data) =>
          (onSuccess == null ? s : onSuccess(s, data)).copyWith(
            isSaving: false,
            // Any message here would read as a refusal of what was recorded.
            errorMessage: null,
            notice: notice,
          ),
        Error(:final error) => s.copyWith(
          isSaving: false,
          errorMessage: error.message,
          mayConfirmOverdraw: error.code == 'BR-77',
        ),
      },
    );
  }

  void _update(
    Emitter<CustomersState> emit,
    CustomersReady Function(CustomersReady) change,
  ) {
    final current = state;
    if (current is! CustomersReady) return;
    _show(emit, change(current));
  }

  /// Emits [next] with the history of the customer it shows: another customer
  /// starts with none, until theirs is read.
  ///
  /// The session is read again with them: the clock passing the cutoff writes
  /// no table, so the stream alone would leave the buttons on (BR-76). It also
  /// says again a read that failed before there was a list to say it on.
  void _show(Emitter<CustomersState> emit, CustomersReady next) {
    final shown = next.selected?.id;
    if (shown == _watchedId) {
      emit(next);
      return;
    }
    _watchedId = shown;
    emit(next.copyWith(movements: null));
    if (shown != null) _watchSellingStatus();
    unawaited(_tab?.cancel());
    _tab = shown == null
        ? null
        : _repository
              .watchTab(shown)
              .listen(
                (movements) => add(
                  CustomersEvent.tabUpdated(
                    customerId: shown,
                    movements: movements,
                  ),
                ),
                onError: (Object _) => add(const CustomersEvent.loadFailed()),
              );
  }

  @override
  Future<void> close() async {
    await _customers?.cancel();
    await _tab?.cancel();
    await _session?.cancel();
    return super.close();
  }
}
