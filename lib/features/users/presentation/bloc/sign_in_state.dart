part of 'sign_in_bloc.dart';

@freezed
sealed class SignInState with _$SignInState {
  const factory SignInState.loading() = SignInLoading;

  const factory SignInState.ready({
    /// Active users only: an inactive one cannot sign in, so they are not
    /// offered. Empty means nobody exists yet — the page sends her to create
    /// the administrator.
    required List<User> users,

    /// Whose PIN is being typed; `null` while she is choosing a name.
    User? selected,

    /// The digits typed so far. Never shown, only counted as dots.
    @Default('') String pin,
    @Default(false) bool isChecking,
    String? errorMessage,
  }) = SignInReady;

  const SignInState._();

  /// How many digits, never which (PR #5 review S9).
  @override
  String toString() => switch (this) {
    SignInLoading() => 'SignInState.loading()',
    SignInReady(:final users, :final selected, :final pin, :final isChecking) =>
      'SignInState.ready(users: ${users.length}, selected: ${selected?.id}, '
          'filled: ${pin.length}, isChecking: $isChecking)',
  };
}
