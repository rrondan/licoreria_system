import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/core/auth/user.dart';

part 'admin_with_recovery_code.freezed.dart';

/// An administrator together with the recovery code just issued for them — BR-116.
///
/// The **only** place the plain code ever exists: it is produced when the
/// administrator is created or recovers her PIN, shown once, and dropped. The
/// database keeps only its salted hash.
@freezed
sealed class AdminWithRecoveryCode with _$AdminWithRecoveryCode {
  const factory AdminWithRecoveryCode({
    required User admin,

    /// Formatted for reading aloud and writing down: `XXXX-XXXX-XXXX`.
    required String recoveryCode,
  }) = _AdminWithRecoveryCode;

  const AdminWithRecoveryCode._();

  /// The code stays out of logs (PR #5 review S9): a BLoC state holding this
  /// would otherwise print it.
  @override
  String toString() =>
      'AdminWithRecoveryCode(admin: $admin, recoveryCode: ****)';
}
