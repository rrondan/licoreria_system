part of 'recover_pin_bloc.dart';

@freezed
sealed class RecoverPinEvent with _$RecoverPinEvent {
  const factory RecoverPinEvent.submitted({
    required String recoveryCode,
    required String newPin,
    required String pinConfirmation,
  }) = RecoverPinSubmitted;

  /// "Ya lo anoté" on the new code — only now is she signed in.
  const factory RecoverPinEvent.codeAcknowledged() = RecoverPinCodeAcknowledged;

  const RecoverPinEvent._();

  /// The event's name only — no code or PIN in a log (PR #5 review S9).
  @override
  String toString() => '$runtimeType';
}
