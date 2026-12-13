part of 'create_admin_bloc.dart';

@freezed
sealed class CreateAdminState with _$CreateAdminState {
  const factory CreateAdminState.form({
    @Default(false) bool isSaving,
    String? errorMessage,
  }) = CreateAdminForm;

  /// The recovery code is on screen, and the administrator does not exist yet:
  /// "Ya lo anoté" saves her (BR-116).
  const factory CreateAdminState.codeIssued(
    FirstAdminDraft draft, {
    @Default(false) bool isSaving,
    String? errorMessage,
  }) = CreateAdminCodeIssued;
}
