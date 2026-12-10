part of 'create_admin_bloc.dart';

@freezed
sealed class CreateAdminState with _$CreateAdminState {
  const factory CreateAdminState.form({
    @Default(false) bool isSaving,
    String? errorMessage,
  }) = CreateAdminForm;

  /// The administrator exists and the recovery code is on screen, once.
  const factory CreateAdminState.codeIssued(AdminWithRecoveryCode issued) =
      CreateAdminCodeIssued;
}
