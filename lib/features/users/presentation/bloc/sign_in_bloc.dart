import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/user.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/domain/repositories/users_repository.dart';
import 'package:licoreria_system/features/users/domain/usecases/sign_in_usecase.dart';
import 'package:licoreria_system/features/users/domain/usecases/user_input_rules.dart';

part 'sign_in_bloc.freezed.dart';
part 'sign_in_event.dart';
part 'sign_in_state.dart';

/// Pick a name, then type the PIN — BR-111, decided 2026-12-09.
///
/// Picking first is what lets two people share a PIN without either learning the
/// other's. The fourth digit submits on its own: there is no "Entrar" button to
/// find at a counter.
///
/// Success is not a state here. [SignInUseCase] sets the current user, and the
/// router, which listens to it, leaves this screen by itself.
@injectable
class SignInBloc extends Bloc<SignInEvent, SignInState> {
  SignInBloc(this._repository, this._signIn)
    : super(const SignInState.loading()) {
    on<SignInOpened>(_onOpened);
    on<SignInUsersUpdated>(_onUsersUpdated);
    on<SignInUserPicked>(_onUserPicked);
    on<SignInUserCleared>(_onUserCleared);
    on<SignInDigitEntered>(_onDigitEntered);
    on<SignInDigitRemoved>(_onDigitRemoved);
  }

  final UsersRepository _repository;
  final SignInUseCase _signIn;

  static const int pinLength = UserInputRules.pinLength;

  StreamSubscription<List<User>>? _subscription;

  Future<void> _onOpened(SignInOpened event, Emitter<SignInState> emit) async {
    await _subscription?.cancel();
    _subscription = _repository.watchUsers().listen(
      (users) => add(SignInEvent.usersUpdated(users)),
    );
  }

  void _onUsersUpdated(SignInUsersUpdated event, Emitter<SignInState> emit) {
    final active = event.users.where((u) => u.isActive).toList();
    final current = state;
    // Keep the selection if that user is still offered; otherwise, with a
    // single user, there is nothing to choose.
    final kept = current is SignInReady
        ? active.where((u) => u.id == current.selected?.id).firstOrNull
        : null;
    final selected = kept ?? (active.length == 1 ? active.single : null);
    emit(
      current is SignInReady
          ? current.copyWith(
              users: active,
              selected: selected,
              pin: selected == current.selected ? current.pin : '',
            )
          : SignInState.ready(users: active, selected: selected),
    );
  }

  void _onUserPicked(SignInUserPicked event, Emitter<SignInState> emit) {
    final current = state;
    if (current is! SignInReady) return;
    final user = current.users.where((u) => u.id == event.userId).firstOrNull;
    if (user == null) return;
    emit(current.copyWith(selected: user, pin: '', errorMessage: null));
  }

  void _onUserCleared(SignInUserCleared event, Emitter<SignInState> emit) {
    final current = state;
    if (current is! SignInReady || current.isChecking) return;
    emit(current.copyWith(selected: null, pin: '', errorMessage: null));
  }

  Future<void> _onDigitEntered(
    SignInDigitEntered event,
    Emitter<SignInState> emit,
  ) async {
    final current = state;
    if (current is! SignInReady) return;
    final user = current.selected;
    if (user == null || current.isChecking) return;
    if (current.pin.length >= pinLength) return;

    final pin = current.pin + event.digit;
    if (pin.length < pinLength) {
      emit(current.copyWith(pin: pin, errorMessage: null));
      return;
    }

    emit(current.copyWith(pin: pin, isChecking: true, errorMessage: null));
    final result = await _signIn(SignInParams(userId: user.id, pin: pin));
    final after = state;
    if (after is! SignInReady) return;
    switch (result) {
      case Success():
        // The router takes it from here. Clearing the PIN means that coming
        // back to this screen after "Cambiar usuario" starts empty.
        emit(after.copyWith(pin: '', isChecking: false));
      case Error(:final error):
        emit(
          after.copyWith(
            pin: '',
            isChecking: false,
            errorMessage: error.message,
          ),
        );
    }
  }

  void _onDigitRemoved(SignInDigitRemoved event, Emitter<SignInState> emit) {
    final current = state;
    if (current is! SignInReady || current.isChecking || current.pin.isEmpty) {
      return;
    }
    emit(
      current.copyWith(pin: current.pin.substring(0, current.pin.length - 1)),
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
