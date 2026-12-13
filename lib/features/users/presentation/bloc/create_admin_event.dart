part of 'create_admin_bloc.dart';

@freezed
sealed class CreateAdminEvent with _$CreateAdminEvent {
  const factory CreateAdminEvent.submitted({
    required String name,
    required String pin,
    required String pinConfirmation,
  }) = CreateAdminSubmitted;

  /// "Ya lo anoté" — only now is she saved, and signed in.
  const factory CreateAdminEvent.codeAcknowledged() =
      CreateAdminCodeAcknowledged;

  const CreateAdminEvent._();

  /// The event's name only — no PIN in a log (PR #5 review S9).
  @override
  String toString() => '$runtimeType';
}
