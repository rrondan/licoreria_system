import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/permission.dart';
import 'package:licoreria_system/core/boleta/boleta.dart';
import 'package:licoreria_system/core/boleta/boleta_book.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/printing/receipt_printing.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale.dart';
import 'package:licoreria_system/features/sales/domain/entities/selling_status.dart';
import 'package:licoreria_system/features/sales/domain/entities/session_sales.dart';
import 'package:licoreria_system/features/sales/domain/repositories/sales_repository.dart';
import 'package:licoreria_system/features/sales/domain/usecases/save_boleta_usecase.dart';
import 'package:licoreria_system/features/sales/domain/usecases/void_sale_usecase.dart';
import 'package:licoreria_system/features/sales/presentation/bloc/selling_status_watch.dart';

part 'sales_list_bloc.freezed.dart';
part 'sales_list_event.dart';
part 'sales_list_state.dart';

/// The Ventas tab: the open session's sales, each one's detail, and voiding
/// — F7, BR-24.
///
/// The sales and the session come in as streams (ADR-0022): a sale recorded
/// at the counter appears here with no reload, and a void shows at once.
@injectable
class SalesListBloc extends Bloc<SalesListEvent, SalesListState>
    with SellingStatusWatch<SalesListEvent, SalesListState> {
  SalesListBloc(
    this._repository,
    this._voidSale,
    this._saveBoleta,
    this._currentUser,
    this._printing, {
    @ignoreParam this.reprintPause = ReceiptPrinting.reprintPause,
  }) : super(const SalesListState.loading()) {
    on<SalesListStarted>(_onStarted);
    on<SalesListSalesUpdated>(_onSalesUpdated);
    on<SalesListSellingStatusUpdated>(_onSellingStatusUpdated);
    on<SalesListBoletaBookUpdated>(_onBoletaBookUpdated);
    on<SalesListLoadFailed>(_onLoadFailed);
    on<SalesListQueryChanged>(_onQueryChanged);
    on<SalesListSaleSelected>(_onSaleSelected);
    on<SalesListSelectionMoved>(_onSelectionMoved);
    on<SalesListVoidSubmitted>(_onVoidSubmitted);
    on<SalesListBoletaSubmitted>(_onBoletaSubmitted);
    on<SalesListReprintRequested>(_onReprintRequested);
    on<SalesListOverdrawRetryShown>(_onOverdrawRetryShown);
    on<SalesListMessageDismissed>(_onMessageDismissed);
  }

  final SalesRepository _repository;
  final VoidSaleUseCase _voidSale;
  final SaveBoletaUseCase _saveBoleta;
  final CurrentUser _currentUser;
  final ReceiptPrinting _printing;

  /// See [ReceiptPrinting.reprintPause]; shorter in tests.
  final Duration reprintPause;

  StreamSubscription<SessionSales?>? _sales;

  /// The last status read, kept while the sales have not arrived yet: the
  /// state has nowhere to hold it until then, and the stream does not say
  /// it again until a table changes (PR #11 review, suggestion 2).
  SellingStatus? _status;

  /// The same for the Boleta book.
  BoletaBook? _book;

  @override
  SalesListEvent boletaBookUpdated(BoletaBook book) =>
      SalesListEvent.boletaBookUpdated(book);

  @override
  SalesRepository get statusSource => _repository;

  @override
  SalesListEvent statusUpdated(SellingStatus status) =>
      SalesListEvent.sellingStatusUpdated(status);

  @override
  SalesListEvent statusFailed() => const SalesListEvent.loadFailed();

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
    watchSellingStatus();
    watchBoletaBook();
  }

  void _onBoletaBookUpdated(
    SalesListBoletaBookUpdated event,
    Emitter<SalesListState> emit,
  ) {
    _book = event.book;
    _update(emit, (s) => s.copyWith(boletaBook: event.book));
  }

  void _onSalesUpdated(
    SalesListSalesUpdated event,
    Emitter<SalesListState> emit,
  ) {
    final current = state;
    emit(
      current is SalesListReady
          ? current.copyWith(sessionSales: event.sales)
          : SalesListState.ready(
              sessionSales: event.sales,
              userId: _currentUser.value?.id,
              mayVoidOthers: _currentUser.can(Permission.voidOthersSales),
              sellingStatus: _status,
              boletaBook: _book,
            ),
    );
  }

  void _onSellingStatusUpdated(
    SalesListSellingStatusUpdated event,
    Emitter<SalesListState> emit,
  ) {
    _status = event.status;
    _update(emit, (s) => s.copyWith(sellingStatus: event.status));
  }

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
    emit(
      current.copyWith(
        isVoiding: true,
        errorMessage: null,
        notice: null,
        overdrawRetry: null,
      ),
    );
    final result = await _voidSale(
      VoidSaleParams(
        saleId: event.sale.id,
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
      // The drawer lost cash while the dialog was open: not an error to read
      // and start over from, but the same question the dialog asks. The page
      // opens it again with her reason, and the warning (PR #11 review, 5).
      case Error(:final error) when error.code == 'BR-77':
        emit(
          after.copyWith(
            isVoiding: false,
            overdrawRetry: (sale: event.sale, reason: event.reason),
          ),
        );
      case Error(:final error):
        rewatchSellingStatusAfter(error);
        emit(after.copyWith(isVoiding: false, errorMessage: error.message));
    }
  }

  Future<void> _onBoletaSubmitted(
    SalesListBoletaSubmitted event,
    Emitter<SalesListState> emit,
  ) async {
    final current = state;
    if (current is! SalesListReady || current.isSavingBoleta) return;
    emit(
      current.copyWith(isSavingBoleta: true, errorMessage: null, notice: null),
    );
    final boleta = event.boleta;
    final result = await _saveBoleta(
      SaveBoletaParams(saleId: event.sale.id, boleta: boleta),
    );
    final number = '${event.sale.receiptNumber}';
    _update(
      emit,
      (s) => switch (result) {
        Success() => s.copyWith(
          isSavingBoleta: false,
          // Any message here would read as a refusal of a recorded Boleta.
          errorMessage: null,
          notice: boleta == null
              ? AppStrings.replace(SalesStrings.boletaRemoved, {
                  'number': number,
                })
              : AppStrings.replace(SalesStrings.boletaSaved, {
                  'boleta': boleta.label,
                  'number': number,
                }),
        ),
        Error(:final error) => s.copyWith(
          isSavingBoleta: false,
          errorMessage: error.message,
        ),
      },
    );
  }

  /// "Reimprimir ticket": queued, never printed here (ADR-0027). A printer
  /// that then fails shows on the dark bar, not on this screen.
  Future<void> _onReprintRequested(
    SalesListReprintRequested event,
    Emitter<SalesListState> emit,
  ) async {
    final current = state;
    if (current is! SalesListReady || current.isReprinting) return;
    emit(current.copyWith(isReprinting: true));
    final result = await _printing.reprintSale(event.sale.id);
    _update(
      emit,
      (s) => switch (result) {
        Success() => s.copyWith(
          errorMessage: null,
          notice: AppStrings.replace(SalesStrings.reprintQueued, {
            'number': '${event.sale.receiptNumber}',
          }),
        ),
        Error(:final error) => s.copyWith(
          isReprinting: false,
          errorMessage: error.message,
          notice: null,
        ),
      },
    );
    if (result is! Success) return;
    await Future<void>.delayed(reprintPause);
    _update(emit, (s) => s.copyWith(isReprinting: false));
  }

  void _onOverdrawRetryShown(
    SalesListOverdrawRetryShown event,
    Emitter<SalesListState> emit,
  ) => _update(emit, (s) => s.copyWith(overdrawRetry: null));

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
    return super.close();
  }
}
