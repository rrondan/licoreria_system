part of 'users_bloc.dart';

@freezed
sealed class UsersEvent with _$UsersEvent {
  const factory UsersEvent.opened() = UsersOpened;

  const factory UsersEvent.usersUpdated(List<User> users) = UsersUsersUpdated;

  const factory UsersEvent.assistantAdded({
    required String name,
    required String pin,
  }) = UsersAssistantAdded;

  const factory UsersEvent.pinChanged({
    required String userId,
    required String pin,
  }) = UsersPinChanged;

  const factory UsersEvent.activeToggled({
    required String userId,
    required bool isActive,
  }) = UsersActiveToggled;
}
