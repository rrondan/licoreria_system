part of 'sign_in_bloc.dart';

@freezed
sealed class SignInEvent with _$SignInEvent {
  const factory SignInEvent.opened() = SignInOpened;

  const factory SignInEvent.usersUpdated(List<User> users) = SignInUsersUpdated;

  const factory SignInEvent.userPicked(String userId) = SignInUserPicked;

  /// Back to the list of names.
  const factory SignInEvent.userCleared() = SignInUserCleared;

  /// One digit, from the pad or the keyboard. The fourth one submits.
  const factory SignInEvent.digitEntered(String digit) = SignInDigitEntered;

  const factory SignInEvent.digitRemoved() = SignInDigitRemoved;

  const SignInEvent._();

  /// The event's name only: a logged run of `digitEntered` would spell the PIN
  /// (PR #5 review S9).
  @override
  String toString() => '$runtimeType';
}
