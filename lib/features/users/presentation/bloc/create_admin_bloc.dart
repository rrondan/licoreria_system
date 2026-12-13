import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/domain/entities/first_admin_draft.dart';
import 'package:licoreria_system/features/users/domain/usecases/create_first_admin_usecase.dart';
import 'package:licoreria_system/features/users/domain/usecases/prepare_first_admin_usecase.dart';
import 'package:licoreria_system/features/users/domain/usecases/start_session_usecase.dart';

part 'create_admin_bloc.freezed.dart';
part 'create_admin_event.dart';
part 'create_admin_state.dart';

/// The last two steps of the first-run setup (F10): the administrator's form,
/// then her recovery code (BR-116). She is saved and signed in on "Ya lo
/// anoté", so a code nobody wrote down belongs to nobody.
@injectable
class CreateAdminBloc extends Bloc<CreateAdminEvent, CreateAdminState> {
  CreateAdminBloc(
    this._prepareFirstAdmin,
    this._createFirstAdmin,
    this._startSession,
  ) : super(const CreateAdminState.form()) {
    on<CreateAdminSubmitted>(_onSubmitted);
    on<CreateAdminCodeAcknowledged>(_onCodeAcknowledged);
  }

  final PrepareFirstAdminUseCase _prepareFirstAdmin;
  final CreateFirstAdminUseCase _createFirstAdmin;
  final StartSessionUseCase _startSession;

  Future<void> _onSubmitted(
    CreateAdminSubmitted event,
    Emitter<CreateAdminState> emit,
  ) async {
    final current = state;
    if (current is! CreateAdminForm || current.isSaving) return;

    // The repeat is the screen's check, not the domain's: it guards against a
    // typo, which only the form can see.
    if (event.pin != event.pinConfirmation) {
      emit(current.copyWith(errorMessage: UsersStrings.validationPinMismatch));
      return;
    }

    emit(current.copyWith(isSaving: true, errorMessage: null));
    final result = await _prepareFirstAdmin(
      PrepareFirstAdminParams(name: event.name, pin: event.pin),
    );
    switch (result) {
      case Success(:final data):
        emit(CreateAdminState.codeIssued(data));
      case Error(:final error):
        emit(CreateAdminState.form(errorMessage: error.message));
    }
  }

  /// A failure keeps the code on screen: it is the one she wrote down, so she
  /// tries again with it.
  Future<void> _onCodeAcknowledged(
    CreateAdminCodeAcknowledged event,
    Emitter<CreateAdminState> emit,
  ) async {
    final current = state;
    if (current is! CreateAdminCodeIssued || current.isSaving) return;

    emit(current.copyWith(isSaving: true, errorMessage: null));
    final created = await _createFirstAdmin(current.draft);
    final result = switch (created) {
      Success(:final data) => await _startSession(data),
      Error() => created,
    };
    if (result case Error(:final error)) {
      emit(current.copyWith(isSaving: false, errorMessage: error.message));
    }
  }
}
