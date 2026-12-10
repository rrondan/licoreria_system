part of 'create_admin_bloc.dart';

@freezed
sealed class CreateAdminEvent with _$CreateAdminEvent {
  const factory CreateAdminEvent.submitted({
    required String name,
    required String pin,
    required String pinConfirmation,
  }) = CreateAdminSubmitted;

  /// "Ya lo anoté" — only now is she signed in.
  const factory CreateAdminEvent.codeAcknowledged() =
      CreateAdminCodeAcknowledged;
}
