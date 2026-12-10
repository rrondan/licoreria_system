import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/cash/constants/cash_strings.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement_type.dart';
import 'package:licoreria_system/features/cash/domain/entities/open_cash_session.dart';
import 'package:licoreria_system/features/cash/domain/repositories/cash_repository.dart';
import 'package:licoreria_system/features/cash/domain/usecases/close_cash_session_usecase.dart';
import 'package:licoreria_system/features/cash/domain/usecases/open_cash_session_usecase.dart';
import 'package:licoreria_system/features/cash/domain/usecases/record_cash_movement_usecase.dart';

part 'cash_session_bloc.freezed.dart';
part 'cash_session_event.dart';
part 'cash_session_state.dart';

/// The cash session as the screen sees it: open or not, its movements, and the
/// three commands — open (BR-70), a withdrawal or deposit (BR-73, BR-77) and
/// close (BR-72, BR-78).
///
/// The session itself comes from the stream: a command only reports how it
/// went, and the change arrives on its own (ADR-0022).
@injectable
class CashSessionBloc extends Bloc<CashSessionEvent, CashSessionState> {
  CashSessionBloc(
    this._repository,
    this._openSession,
    this._recordMovement,
    this._closeSession,
  ) : super(const CashSessionState.loading()) {
    on<CashSessionOpened>(_onOpened);
    on<CashSessionUpdated>(_onUpdated);
    on<CashSessionLoadFailed>(_onLoadFailed);
    on<CashSessionOpeningSubmitted>(_onOpeningSubmitted);
    on<CashSessionMovementSubmitted>(_onMovementSubmitted);
    on<CashSessionClosingSubmitted>(_onClosingSubmitted);
  }

  final CashRepository _repository;
  final OpenCashSessionUseCase _openSession;
  final RecordCashMovementUseCase _recordMovement;
  final CloseCashSessionUseCase _closeSession;

  StreamSubscription<OpenCashSession?>? _subscription;

  Future<void> _onOpened(
    CashSessionOpened event,
    Emitter<CashSessionState> emit,
  ) async {
    await _subscription?.cancel();
    _subscription = _repository.watchOpenSession().listen(
      (session) => add(CashSessionEvent.sessionUpdated(session)),
      // A failed read is shown, not swallowed (D6.4's lesson).
      onError: (Object _) => add(const CashSessionEvent.loadFailed()),
    );
  }

  void _onUpdated(CashSessionUpdated event, Emitter<CashSessionState> emit) {
    final current = state;
    emit(
      current is CashSessionReady
          ? current.copyWith(session: event.session)
          : CashSessionState.ready(session: event.session),
    );
  }

  void _onLoadFailed(
    CashSessionLoadFailed event,
    Emitter<CashSessionState> emit,
  ) {
    final current = state;
    emit(
      current is CashSessionReady
          ? current.copyWith(errorMessage: CashStrings.loadFailed)
          : const CashSessionState.failed(CashStrings.loadFailed),
    );
  }

  Future<void> _onOpeningSubmitted(
    CashSessionOpeningSubmitted event,
    Emitter<CashSessionState> emit,
  ) => _run(
    emit,
    () => _openSession(OpenCashSessionParams(openingFloat: event.openingFloat)),
    notice: CashStrings.sessionOpened,
  );

  Future<void> _onMovementSubmitted(
    CashSessionMovementSubmitted event,
    Emitter<CashSessionState> emit,
  ) => _run(
    emit,
    () => _recordMovement(
      RecordCashMovementParams(
        type: event.type,
        amount: event.amount,
        reason: event.reason,
        allowOverdraw: event.allowOverdraw,
      ),
    ),
    notice: CashStrings.movementRecorded,
  );

  Future<void> _onClosingSubmitted(
    CashSessionClosingSubmitted event,
    Emitter<CashSessionState> emit,
  ) => _run(
    emit,
    () => _closeSession(
      CloseCashSessionParams(
        countedAmount: event.countedAmount,
        notes: event.notes,
      ),
    ),
    notice: CashStrings.sessionClosedNotice,
  );

  /// Runs a command once at a time, and reports it.
  Future<void> _run<T>(
    Emitter<CashSessionState> emit,
    Future<Result<T, AppError>> Function() command, {
    required String notice,
  }) async {
    final before = state;
    if (before is! CashSessionReady || before.isSaving) return;
    emit(before.copyWith(isSaving: true, errorMessage: null, notice: null));

    final result = await command();
    // Re-read after the await: the stream may have emitted meanwhile.
    final after = state;
    if (after is! CashSessionReady) return;
    switch (result) {
      case Success():
        emit(after.copyWith(isSaving: false, notice: notice));
      case Error(:final error):
        emit(after.copyWith(isSaving: false, errorMessage: error.message));
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
