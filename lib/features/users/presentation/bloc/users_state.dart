part of 'users_bloc.dart';

@freezed
sealed class UsersState with _$UsersState {
  const factory UsersState.loading() = UsersLoading;

  const factory UsersState.ready({
    required List<User> users,

    /// A refusal or a failure, shown above the list. The list stays.
    String? errorMessage,

    /// A confirmation, such as "PIN cambiado.", replaced by the next action.
    String? notice,
  }) = UsersReady;
}
