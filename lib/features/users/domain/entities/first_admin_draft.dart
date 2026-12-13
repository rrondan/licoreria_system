import 'package:freezed_annotation/freezed_annotation.dart';

part 'first_admin_draft.freezed.dart';

/// The first administrator while her recovery code is on screen, before she
/// exists — BR-116.
///
/// She is saved only once the code is on paper. Saved before, closing the app
/// here left an administrator whose code nobody had seen.
@freezed
sealed class FirstAdminDraft with _$FirstAdminDraft {
  const factory FirstAdminDraft({
    required String name,
    required String pin,

    /// Formatted for writing down: `XXXX-XXXX-XXXX`.
    required String recoveryCode,
  }) = _FirstAdminDraft;

  const FirstAdminDraft._();

  /// The PIN and the code stay out of logs (PR #5 review S9).
  @override
  String toString() =>
      'FirstAdminDraft(name: $name, pin: ****, recoveryCode: ****)';
}
