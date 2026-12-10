import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/domain/entities/admin_with_recovery_code.dart';
import 'package:licoreria_system/features/users/domain/usecases/recover_admin_pin_usecase.dart';

part 'recover_pin_bloc.freezed.dart';
part 'recover_pin_event.dart';
part 'recover_pin_state.dart';

/// "Olvidé mi PIN" — BR-116. The same two steps as creating the administrator:
/// the form, then the new code, then she is in.
@injectable
class RecoverPinBloc extends Bloc<RecoverPinEvent, RecoverPinState> {
  RecoverPinBloc(this._recover, this._currentUser)
    : super(const RecoverPinState.form()) {
    on<RecoverPinSubmitted>(_onSubmitted);
    on<RecoverPinCodeAcknowledged>(_onCodeAcknowledged);
  }

  final RecoverAdminPinUseCase _recover;
  final CurrentUser _currentUser;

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

  void _onCodeAcknowledged(
    RecoverPinCodeAcknowledged event,
    Emitter<RecoverPinState> emit,
  ) {
    if (state case RecoverPinCodeIssued(:final issued)) {
      _currentUser.signIn(issued.admin);
    }
  }
}
