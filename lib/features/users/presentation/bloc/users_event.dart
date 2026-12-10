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

    /// The target administrator's PIN now — BR-118. `null` for an assistant.
    String? currentPin,
  }) = UsersPinChanged;

  const factory UsersEvent.activeToggled({
    required String userId,
    required bool isActive,
  }) = UsersActiveToggled;

  const UsersEvent._();

  /// The event's name only — no PIN in a log (PR #5 review S9).
  @override
  String toString() => '$runtimeType';
}
