import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/user.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/domain/repositories/users_repository.dart';
import 'package:licoreria_system/features/users/domain/usecases/change_pin_usecase.dart';
import 'package:licoreria_system/features/users/domain/usecases/create_assistant_usecase.dart';
import 'package:licoreria_system/features/users/domain/usecases/set_user_active_usecase.dart';

part 'users_bloc.freezed.dart';
part 'users_event.dart';
part 'users_state.dart';

/// The administrator's list of users: add an assistant, change a PIN,
/// deactivate or reactivate — ADR-0036.
///
/// Every command goes through a use case that checks the role again, so this
/// screen reached by a stale route still cannot change anything (BR-113).
@injectable
class UsersBloc extends Bloc<UsersEvent, UsersState> {
  UsersBloc(
    this._repository,
    this._createAssistant,
    this._changePin,
    this._setUserActive,
  ) : super(const UsersState.loading()) {
    on<UsersOpened>(_onOpened);
    on<UsersUsersUpdated>(_onUsersUpdated);
    on<UsersAssistantAdded>(_onAssistantAdded);
    on<UsersPinChanged>(_onPinChanged);
    on<UsersActiveToggled>(_onActiveToggled);
  }

  final UsersRepository _repository;
  final CreateAssistantUseCase _createAssistant;
  final ChangePinUseCase _changePin;
  final SetUserActiveUseCase _setUserActive;

  StreamSubscription<List<User>>? _subscription;

  Future<void> _onOpened(UsersOpened event, Emitter<UsersState> emit) async {
    await _subscription?.cancel();
    _subscription = _repository.watchUsers().listen(
      (users) => add(UsersEvent.usersUpdated(users)),
    );
  }

  void _onUsersUpdated(UsersUsersUpdated event, Emitter<UsersState> emit) {
    final current = state;
    emit(
      current is UsersReady
          ? current.copyWith(users: event.users)
          : UsersState.ready(users: event.users),
    );
  }

  Future<void> _onAssistantAdded(
    UsersAssistantAdded event,
    Emitter<UsersState> emit,
  ) => _run(
    emit,
    () => _createAssistant(
      CreateAssistantParams(name: event.name, pin: event.pin),
    ),
    notice: UsersStrings.assistantAdded,
  );

  Future<void> _onPinChanged(UsersPinChanged event, Emitter<UsersState> emit) =>
      _run(
        emit,
        () => _changePin(
          ChangePinParams(
            userId: event.userId,
            pin: event.pin,
            currentPin: event.currentPin,
          ),
        ),
        notice: UsersStrings.pinChanged,
      );

  Future<void> _onActiveToggled(
    UsersActiveToggled event,
    Emitter<UsersState> emit,
  ) => _run(
    emit,
    () => _setUserActive(
      SetUserActiveParams(userId: event.userId, isActive: event.isActive),
    ),
  );

  /// Runs a command and reports it. The list itself is not touched: the
  /// stream brings the change.
  Future<void> _run<T>(
    Emitter<UsersState> emit,
    Future<Result<T, AppError>> Function() command, {
    String? notice,
  }) async {
    if (state is! UsersReady) return;
    final result = await command();
    // Re-read after the await: the stream may have emitted meanwhile.
    final after = state;
    if (after is! UsersReady) return;
    switch (result) {
      case Success():
        emit(after.copyWith(errorMessage: null, notice: notice));
      case Error(:final error):
        emit(after.copyWith(errorMessage: error.message, notice: null));
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
