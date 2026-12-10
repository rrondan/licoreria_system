import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/domain/entities/admin_with_recovery_code.dart';
import 'package:licoreria_system/features/users/domain/usecases/create_first_admin_usecase.dart';
import 'package:licoreria_system/features/users/domain/usecases/start_session_usecase.dart';

part 'create_admin_bloc.freezed.dart';
part 'create_admin_event.dart';
part 'create_admin_state.dart';

/// "Crear administrador", the screen of a system with no users — decided
/// 2026-12-09, until the Phase 3 wizard absorbs it as one of its steps.
///
/// Two steps: the form, then the recovery code (BR-116). She is signed in only on
/// "Ya lo anoté", so the code cannot be skipped past by accident.
@injectable
class CreateAdminBloc extends Bloc<CreateAdminEvent, CreateAdminState> {
  CreateAdminBloc(this._createFirstAdmin, this._startSession)
    : super(const CreateAdminState.form()) {
    on<CreateAdminSubmitted>(_onSubmitted);
    on<CreateAdminCodeAcknowledged>(_onCodeAcknowledged);
  }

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
    final result = await _createFirstAdmin(
      CreateFirstAdminParams(name: event.name, pin: event.pin),
    );
    switch (result) {
      case Success(:final data):
        emit(CreateAdminState.codeIssued(data));
      case Error(:final error):
        emit(CreateAdminState.form(errorMessage: error.message));
    }
  }

  Future<void> _onCodeAcknowledged(
    CreateAdminCodeAcknowledged event,
    Emitter<CreateAdminState> emit,
  ) async {
    if (state case CreateAdminCodeIssued(:final issued)) {
      final started = await _startSession(issued.admin);
      if (started case Error(:final error)) {
        emit(CreateAdminState.form(errorMessage: error.message));
      }
    }
  }
}
