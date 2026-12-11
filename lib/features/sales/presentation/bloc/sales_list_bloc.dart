import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale.dart';
import 'package:licoreria_system/features/sales/domain/entities/selling_status.dart';
import 'package:licoreria_system/features/sales/domain/entities/session_sales.dart';
import 'package:licoreria_system/features/sales/domain/repositories/sales_repository.dart';
import 'package:licoreria_system/features/sales/domain/usecases/void_sale_usecase.dart';

part 'sales_list_bloc.freezed.dart';
part 'sales_list_event.dart';
part 'sales_list_state.dart';

/// The Ventas tab: the open session's sales, each one's detail, and voiding
/// — F7, BR-24.
///
/// The sales and the session come in as streams (ADR-0022): a sale recorded
/// at the counter appears here with no reload, and a void shows at once.
@injectable
class SalesListBloc extends Bloc<SalesListEvent, SalesListState> {
  SalesListBloc(this._repository, this._voidSale, this._currentUser)
    : super(const SalesListState.loading()) {
    on<SalesListStarted>(_onStarted);
    on<SalesListSalesUpdated>(_onSalesUpdated);
    on<SalesListSellingStatusUpdated>(_onSellingStatusUpdated);
    on<SalesListLoadFailed>(_onLoadFailed);
    on<SalesListQueryChanged>(_onQueryChanged);
    on<SalesListSaleSelected>(_onSaleSelected);
    on<SalesListSelectionMoved>(_onSelectionMoved);
    on<SalesListVoidSubmitted>(_onVoidSubmitted);
    on<SalesListMessageDismissed>(_onMessageDismissed);
  }

  final SalesRepository _repository;
  final VoidSaleUseCase _voidSale;
  final CurrentUser _currentUser;

  StreamSubscription<SessionSales?>? _sales;
  StreamSubscription<SellingStatus>? _status;

  /// Why [sale] cannot be voided by whoever is signed in, or `null` when it
  /// can. A voided sale has nothing to void. The page shows this in place of
  /// the button, and the use case checks the same rule (BR-110).
  String? whyCannotVoid(Sale sale) {
    final current = state;
    if (sale.isVoided || current is! SalesListReady) return null;
    if (current.sellingStatus is SellingEarlierDaySession) {
      return SalesStrings.cannotVoidEarlierDay;
    }
    if (!VoidSaleUseCase.canVoid(sale, _currentUser)) {
      return SalesStrings.cannotVoidOthers;
    }
    return null;
  }

  Future<void> _onStarted(
    SalesListStarted event,
    Emitter<SalesListState> emit,
  ) async {
    await _sales?.cancel();
    // A failed read is shown, not swallowed (D6.4's lesson).
    _sales = _repository.watchSessionSales().listen(
      (sales) => add(SalesListEvent.salesUpdated(sales)),
      onError: (Object _) => add(const SalesListEvent.loadFailed()),
    );
    _watchStatus();
  }

  /// (Re)subscribes to the session: the first emission reads it afresh, so
  /// a refusal for a session past its business day turns the button off
  /// (as the sale screen does since the PR #10 review, suggestion 6).
  void _watchStatus() {
    unawaited(_status?.cancel());
    _status = _repository.watchSellingStatus().listen(
      (status) => add(SalesListEvent.sellingStatusUpdated(status)),
      onError: (Object _) => add(const SalesListEvent.loadFailed()),
    );
  }

  void _onSalesUpdated(
    SalesListSalesUpdated event,
    Emitter<SalesListState> emit,
  ) {
    final current = state;
    emit(
      current is SalesListReady
          ? current.copyWith(sessionSales: event.sales)
          : SalesListState.ready(sessionSales: event.sales),
    );
  }

  void _onSellingStatusUpdated(
    SalesListSellingStatusUpdated event,
    Emitter<SalesListState> emit,
  ) => _update(emit, (s) => s.copyWith(sellingStatus: event.status));

  void _onLoadFailed(SalesListLoadFailed event, Emitter<SalesListState> emit) {
    final current = state;
    emit(
      current is SalesListReady
          ? current.copyWith(errorMessage: SalesStrings.loadFailed)
          : const SalesListState.failed(SalesStrings.loadFailed),
    );
  }

  void _onQueryChanged(
    SalesListQueryChanged event,
    Emitter<SalesListState> emit,
  ) => _update(emit, (s) => s.copyWith(query: event.query, selectedId: null));

  void _onSaleSelected(
    SalesListSaleSelected event,
    Emitter<SalesListState> emit,
  ) => _update(emit, (s) => s.copyWith(selectedId: event.saleId));

  void _onSelectionMoved(
    SalesListSelectionMoved event,
    Emitter<SalesListState> emit,
  ) => _update(emit, (s) {
    final sales = s.visibleSales;
    final selected = s.selected;
    if (selected == null) return s;
    final index = (sales.indexOf(selected) + event.delta).clamp(
      0,
      sales.length - 1,
    );
    return s.copyWith(selectedId: sales[index].id);
  });

  Future<void> _onVoidSubmitted(
    SalesListVoidSubmitted event,
    Emitter<SalesListState> emit,
  ) async {
    final current = state;
    if (current is! SalesListReady || current.isVoiding) return;
    emit(current.copyWith(isVoiding: true, errorMessage: null, notice: null));
    final result = await _voidSale(
      VoidSaleParams(
        sale: event.sale,
        reason: event.reason,
        allowOverdraw: event.allowOverdraw,
      ),
    );
    final after = state;
    if (after is! SalesListReady) return;
    switch (result) {
      case Success():
        emit(
          after.copyWith(
            isVoiding: false,
            notice: AppStrings.replace(SalesStrings.saleVoided, {
              'number': '${event.sale.receiptNumber}',
            }),
          ),
        );
      case Error(:final error):
        if (error.code case 'BR-20' || 'BR-76') _watchStatus();
        emit(after.copyWith(isVoiding: false, errorMessage: error.message));
    }
  }

  void _onMessageDismissed(
    SalesListMessageDismissed event,
    Emitter<SalesListState> emit,
  ) => _update(emit, (s) => s.copyWith(errorMessage: null, notice: null));

  void _update(
    Emitter<SalesListState> emit,
    SalesListReady Function(SalesListReady) change,
  ) {
    final current = state;
    if (current is! SalesListReady) return;
    emit(change(current));
  }

  @override
  Future<void> close() async {
    await _sales?.cancel();
    await _status?.cancel();
    return super.close();
  }
}
