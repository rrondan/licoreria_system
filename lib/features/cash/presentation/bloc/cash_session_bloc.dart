import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/boleta/boleta.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/printing/receipt_printing.dart';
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
/// close (BR-72, BR-78) — and printing the latest close again (BR-74).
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
    this._printing, {
    @ignoreParam this.reprintPause = ReceiptPrinting.reprintPause,
  }) : super(const CashSessionState.loading()) {
    on<CashSessionOpened>(_onOpened);
    on<CashSessionUpdated>(_onUpdated);
    on<CashSessionClosedSessionChecked>(_onClosedSessionChecked);
    on<CashSessionLoadFailed>(_onLoadFailed);
    on<CashSessionOpeningSubmitted>(_onOpeningSubmitted);
    on<CashSessionMovementSubmitted>(_onMovementSubmitted);
    on<CashSessionClosingSubmitted>(_onClosingSubmitted);
    on<CashSessionCloseReprintRequested>(_onCloseReprintRequested);
    on<CashSessionMessageDismissed>(_onMessageDismissed);
  }

  final CashRepository _repository;
  final OpenCashSessionUseCase _openSession;
  final RecordCashMovementUseCase _recordMovement;
  final CloseCashSessionUseCase _closeSession;
  final ReceiptPrinting _printing;

  /// See [ReceiptPrinting.reprintPause]; shorter in tests.
  final Duration reprintPause;

  StreamSubscription<OpenCashSession?>? _subscription;
  StreamSubscription<bool>? _closedSessions;

  /// The last answer, kept while the session has not arrived yet: the state
  /// has nowhere to hold it until then, and the stream will not repeat it.
  bool _hasClosedSession = false;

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
    await _closedSessions?.cancel();
    _closedSessions = _repository.watchHasClosedSession().listen(
      (exists) => add(CashSessionEvent.closedSessionChecked(exists: exists)),
      onError: (Object _) => add(const CashSessionEvent.loadFailed()),
    );
  }

  void _onClosedSessionChecked(
    CashSessionClosedSessionChecked event,
    Emitter<CashSessionState> emit,
  ) {
    _hasClosedSession = event.exists;
    final current = state;
    if (current is! CashSessionReady) return;
    emit(current.copyWith(hasClosedSession: event.exists));
  }

  void _onUpdated(CashSessionUpdated event, Emitter<CashSessionState> emit) {
    final current = state;
    emit(
      current is CashSessionReady
          ? current.copyWith(session: event.session)
          : CashSessionState.ready(
              session: event.session,
              hasClosedSession: _hasClosedSession,
            ),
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
        consolidatedBoleta: event.consolidatedBoleta,
      ),
    ),
    notice: CashStrings.sessionClosedNotice,
  );

  /// Queued, never printed here (ADR-0027): a printer that then fails shows
  /// on the dark bar. Apart from [_run], so the pause after it does not hold
  /// up opening the session.
  Future<void> _onCloseReprintRequested(
    CashSessionCloseReprintRequested event,
    Emitter<CashSessionState> emit,
  ) async {
    final before = state;
    if (before is! CashSessionReady || before.isSaving || before.isReprinting) {
      return;
    }
    emit(before.copyWith(isReprinting: true, errorMessage: null, notice: null));

    final result = await _printing.reprintLastClose();
    final after = state;
    if (after is! CashSessionReady) return;
    switch (result) {
      case Success():
        emit(after.copyWith(notice: CashStrings.closeReprintQueued));
      case Error(:final error):
        // Nothing was queued: she may press again at once.
        emit(after.copyWith(isReprinting: false, errorMessage: error.message));
        return;
    }
    await Future<void>.delayed(reprintPause);
    final later = state;
    if (later is CashSessionReady) emit(later.copyWith(isReprinting: false));
  }

  void _onMessageDismissed(
    CashSessionMessageDismissed event,
    Emitter<CashSessionState> emit,
  ) {
    final current = state;
    if (current is! CashSessionReady) return;
    emit(current.copyWith(errorMessage: null, notice: null));
  }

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
        // Any message here would read as a refusal of what was recorded.
        emit(
          after.copyWith(isSaving: false, errorMessage: null, notice: notice),
        );
      case Error(:final error):
        emit(after.copyWith(isSaving: false, errorMessage: error.message));
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    await _closedSessions?.cancel();
    return super.close();
  }
}
