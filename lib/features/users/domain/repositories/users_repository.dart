import 'package:licoreria_system/core/auth/user.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/users/domain/entities/admin_with_recovery_code.dart';

/// Users and their credentials — ADR-0036.
///
/// Reads are a stream and commands are futures (ADR-0022). **PINs and recovery
/// codes go in as plain text and never come out**: hashing, salting and comparing
/// happen below this contract, so nothing in `domain/` or `presentation/` ever
/// holds a hash.
abstract interface class UsersRepository {
  /// Every user not deleted, administrators first, then by name. Inactive ones
  /// included: the management screen shows them, sign-in filters them.
  Stream<List<User>> watchUsers();

  /// One user, without credentials — for a rule that depends on the role, such
  /// as BR-118.
  Future<Result<User, AppError>> findUser(String userId);

  /// The user, if [pin] is theirs and they are active. A wrong PIN is
  /// `AppError.business`, and says nothing about whose PIN it might be. Wrong
  /// PINs are counted, and after five in a row the next try waits (BR-117):
  /// that refusal is `AppError.business` with code `BR-117`.
  Future<Result<User, AppError>> verifyPin({
    required String userId,
    required String pin,
  });

  /// A fresh recovery code for the first administrator, formatted for writing
  /// down. Nothing is saved. Refused when any user already exists.
  Future<Result<String, AppError>> issueFirstRecoveryCode();

  /// The first administrator, with the recovery code she wrote down — the other
  /// half of INV-24. Refused when any user already exists.
  Future<Result<User, AppError>> createFirstAdmin({
    required String name,
    required String pin,
    required String recoveryCode,
  });

  Future<Result<User, AppError>> createAssistant({
    required String name,
    required String pin,
  });

  Future<Result<void, AppError>> changePin({
    required String userId,
    required String pin,
  });

  /// Refused when it would leave no active administrator — INV-24.
  Future<Result<void, AppError>> setUserActive({
    required String userId,
    required bool isActive,
  });

  /// BR-116: sets [newPin] on the administrator whose code [recoveryCode] is,
  /// and issues a new code in the same transaction. The old one stops working.
  Future<Result<AdminWithRecoveryCode, AppError>> recoverAdminPin({
    required String recoveryCode,
    required String newPin,
  });
}
