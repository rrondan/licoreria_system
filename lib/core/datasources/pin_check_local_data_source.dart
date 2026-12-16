import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/credential_hasher.dart';
import 'package:licoreria_system/core/auth/pin_attempt_rules.dart';
import 'package:licoreria_system/core/auth/user.dart';
import 'package:licoreria_system/core/auth/user_role.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/datasources/base_local_data_source.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/clock.dart';

/// Checks a user's PIN against `users`, with the wait after wrong ones —
/// BR-111 and BR-117.
///
/// **Why this sits in `core/` and not in `users`.** Two features check a PIN:
/// sign-in, and the purchase, where the administrator types hers to authorize
/// the assistant (BR-115). A feature cannot import another (CLAUDE.md,
/// Architecture), and two copies of the wait would drift, so the one check
/// moved up.
///
/// Hashing is not done here: the hasher's check is handed in as a function, as
/// the users datasource is handed it. No hash ever leaves this class.
@lazySingleton
class PinCheckLocalDataSource extends BaseLocalDataSource {
  const PinCheckLocalDataSource(super.database, this._clock);

  /// What time it is: the wait is measured with it.
  final Clock _clock;

  /// BR-111 and BR-117: whether [userId]'s PIN is right, counting the wrong ones
  /// and refusing to check one during the wait they earned.
  ///
  /// [matches] is the hasher's verification, handed in because hashing is not
  /// this class's job. It runs **outside** the transaction — it takes about
  /// 300 ms — and the count is then written in a short one that re-reads it.
  ///
  /// An unknown user reads like a wrong PIN: the screen picked the user from a
  /// list, so the only way to reach "unknown" is a stale list. The count and the
  /// wait are local state: no `updated_at`, no outbox row.
  Future<User> checkPin(
    String userId, {
    required Future<bool> Function(HashedSecret stored) matches,
  }) => guard(() async {
    final row = await _liveRow(userId);
    if (row == null) throw _wrongPin;

    final now = _now();
    if (row.pinLockedUntil case final until? when now < until) {
      throw _waitFor(Duration(milliseconds: until - now));
    }

    final isRight = await matches((hash: row.pinHash, salt: row.pinSalt));
    final failures = await database.transaction(() async {
      final current = await _liveRow(userId);
      if (current == null) throw _missing('checkPin');
      final failures = isRight ? 0 : current.failedPinAttempts + 1;
      final wait = PinAttemptRules.waitAfter(failures);
      final lockedUntil = wait == Duration.zero
          ? null
          : now + wait.inMilliseconds;
      if (failures != current.failedPinAttempts ||
          lockedUntil != current.pinLockedUntil) {
        await (database.update(
          database.usersTable,
        )..where((u) => u.id.equals(userId))).write(
          UsersTableCompanion(
            failedPinAttempts: Value(failures),
            pinLockedUntil: Value(lockedUntil),
          ),
        );
      }
      return failures;
    });

    if (!isRight) {
      final wait = PinAttemptRules.waitAfter(failures);
      throw wait == Duration.zero ? _wrongPin : _waitFor(wait);
    }
    if (!row.isActive) {
      throw const AppError.business(
        message: AppStrings.userInactive,
        code: 'BR-111',
        context: 'checkPin',
      );
    }
    return _toUser(row);
  }, context: 'checkPin');

  /// The active administrator, for the purchase's authorization panel to ask
  /// for (BR-115). INV-24 always keeps one; with more than one, the first
  /// created, so the panel names the same person every time.
  Future<User> activeAdministrator() => guard(() async {
    final row =
        await (database.select(database.usersTable)
              ..where(
                (u) =>
                    u.role.equals(UserRole.admin.name) &
                    u.isActive.equals(true) &
                    u.deletedAt.isNull(),
              )
              ..orderBy([
                (u) => OrderingTerm(expression: u.createdAt),
                (u) => OrderingTerm(expression: u.id),
              ])
              ..limit(1))
            .getSingleOrNull();
    if (row == null) throw _missing('activeAdministrator');
    return _toUser(row);
  }, context: 'activeAdministrator');

  Future<UsersTableData?> _liveRow(String userId) =>
      (database.select(database.usersTable)
            ..where((u) => u.id.equals(userId) & u.deletedAt.isNull()))
          .getSingleOrNull();

  static const AppError _wrongPin = AppError.business(
    message: AppStrings.wrongPin,
    code: 'BR-111',
    context: 'checkPin',
  );

  static AppError _waitFor(Duration remaining) => AppError.business(
    message: AppStrings.replace(AppStrings.pinLocked, {
      'wait': PinAttemptRules.describe(remaining),
    }),
    code: 'BR-117',
    context: 'checkPin',
  );

  static AppError _missing(String context) =>
      AppErrorFactories.persistenceMissingReference(
        code: 'users',
        context: context,
      );

  int _now() => _clock.now().millisecondsSinceEpoch;

  static User _toUser(UsersTableData row) => User(
    id: row.id,
    name: row.name,
    role: UserRole.fromName(row.role),
    isActive: row.isActive,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
    deletedAt: row.deletedAt,
  );
}
