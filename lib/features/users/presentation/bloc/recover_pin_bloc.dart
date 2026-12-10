import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/domain/entities/admin_with_recovery_code.dart';
import 'package:licoreria_system/features/users/domain/usecases/recover_admin_pin_usecase.dart';
import 'package:licoreria_system/features/users/domain/usecases/start_session_usecase.dart';

part 'recover_pin_bloc.freezed.dart';
part 'recover_pin_event.dart';
part 'recover_pin_state.dart';

/// "Olvidé mi PIN" — BR-116. The same two steps as creating the administrator:
/// the form, then the new code, then she is in.
@injectable
class RecoverPinBloc extends Bloc<RecoverPinEvent, RecoverPinState> {
  RecoverPinBloc(this._recover, this._startSession)
    : super(const RecoverPinState.form()) {
    on<RecoverPinSubmitted>(_onSubmitted);
    on<RecoverPinCodeAcknowledged>(_onCodeAcknowledged);
  }

  final RecoverAdminPinUseCase _recover;
  final StartSessionUseCase _startSession;

  Future<void> _onSubmitted(
    RecoverPinSubmitted event,
    Emitter<RecoverPinState> emit,
  ) async {
    final current = state;
    if (current is! RecoverPinForm || current.isSaving) return;

    if (event.newPin != event.pinConfirmation) {
      emit(current.copyWith(errorMessage: UsersStrings.validationPinMismatch));
      return;
    }

    emit(current.copyWith(isSaving: true, errorMessage: null));
    final result = await _recover(
      RecoverAdminPinParams(
        recoveryCode: event.recoveryCode,
        newPin: event.newPin,
      ),
    );
    switch (result) {
      case Success(:final data):
        emit(RecoverPinState.codeIssued(data));
      case Error(:final error):
        emit(RecoverPinState.form(errorMessage: error.message));
    }
  }

  Future<void> _onCodeAcknowledged(
    RecoverPinCodeAcknowledged event,
    Emitter<RecoverPinState> emit,
  ) async {
    if (state case RecoverPinCodeIssued(:final issued)) {
      final started = await _startSession(issued.admin);
      if (started case Error(:final error)) {
        emit(RecoverPinState.form(errorMessage: error.message));
      }
    }
  }
}
