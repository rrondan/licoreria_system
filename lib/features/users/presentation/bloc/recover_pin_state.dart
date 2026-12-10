part of 'recover_pin_bloc.dart';

@freezed
sealed class RecoverPinState with _$RecoverPinState {
  const factory RecoverPinState.form({
    @Default(false) bool isSaving,
    String? errorMessage,
  }) = RecoverPinForm;

  /// The new PIN is set and the new recovery code is on screen, once.
  const factory RecoverPinState.codeIssued(AdminWithRecoveryCode issued) =
      RecoverPinCodeIssued;
}
