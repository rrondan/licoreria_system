import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/user.dart';
import 'package:licoreria_system/core/auth/user_role.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/datasources/base_local_data_source.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/clock.dart';
import 'package:licoreria_system/core/utils/search_text.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/data/security/credential_hasher.dart';
import 'package:licoreria_system/features/users/domain/usecases/pin_attempt_rules.dart';

/// Reads and writes `users` — ADR-0036.
///
/// Hashing is not done here: this class stores the hashes it is handed, and is
/// handed the hasher's check as a function when it must compare one. What *is*
/// done here is every rule that needs the row or the whole table: INV-24, "the
/// first administrator only when there are no users", the wait after wrong PINs
/// (BR-117), and the business errors they raise. CLAUDE.md puts that
/// classification in the datasource; the repository re-propagates (PR #5 review
/// S7). No hash ever leaves this class.
///
/// The outbox payload for a user **leaves out the four credential columns**: the
/// data model says they never travel to Supabase in Phase 6, and the cheapest
/// place to guarantee it is the only place that writes the payload.
@lazySingleton
class UsersLocalDataSource extends BaseLocalDataSource {
  const UsersLocalDataSource(super.database, this._clock, this._outbox);

  /// What time it is; every timestamp written here comes from it.
  final Clock _clock;

  /// Each write's `sync_outbox` row, inside the same transaction (ADR-0029).
  final OutboxWriter _outbox;

  /// Administrators first, then by name.
  Stream<List<User>> watchUsers() {
    final query = database.select(database.usersTable)
      ..where((row) => row.deletedAt.isNull())
      ..orderBy([(row) => OrderingTerm(expression: row.id)]);
    return query.watch().map((rows) {
      final users = SearchText.alphabetical(
        rows.map(_toUser),
        textOf: (user) => user.name,
      );
      return [
        for (final role in UserRole.values)
          ...users.where((user) => user.role == role),
      ];
    });
  }

  /// The user, without credentials — for a use case that decides by role.
  Future<User> findUser(String userId) =>
      guard(() async => _toUser(await _byId(userId)), context: 'findUser');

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
      final current = await _byId(userId);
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
        message: UsersStrings.userInactive,
        code: 'BR-111',
        context: 'checkPin',
      );
    }
    return _toUser(row);
  }, context: 'checkPin');

  /// BR-116: the **active** administrator whose recovery code [matches]. There
  /// is usually one; the code is checked against each. An inactive one is
  /// skipped (PR #5 review S2): recovering would sign her straight in.
  Future<User> findAdminByRecoveryCode({
    required Future<bool> Function(HashedSecret stored) matches,
  }) => guard(() async {
    final rows =
        await (database.select(database.usersTable)..where(
              (u) =>
                  u.role.equals(UserRole.admin.name) &
                  u.isActive.equals(true) &
                  u.deletedAt.isNull() &
                  u.recoveryHash.isNotNull(),
            ))
            .get();
    for (final row in rows) {
      final recovery = (hash: row.recoveryHash!, salt: row.recoverySalt!);
      if (await matches(recovery)) return _toUser(row);
    }
    throw const AppError.business(
      message: UsersStrings.wrongRecoveryCode,
      code: 'BR-116',
      context: 'findAdminByRecoveryCode',
    );
  }, context: 'findAdminByRecoveryCode');

  /// Refuses when any user exists — including a deleted one, so an emptied
  /// table cannot be mistaken for a fresh install.
  Future<void> requireNoUsers() => guard(() async {
    if (await database.usersTable.count().getSingle() > 0) {
      throw const AppError.business(
        message: UsersStrings.usersAlreadyExist,
        code: 'INV-24',
        context: 'requireNoUsers',
      );
    }
  }, context: 'requireNoUsers');

  /// The first user of the system, with [requireNoUsers] checked inside the
  /// transaction.
  Future<User> insertFirstAdmin({
    required String name,
    required HashedSecret pin,
    required HashedSecret recovery,
  }) => transaction(() async {
    await requireNoUsers();
    return _insert(
      name: name,
      role: UserRole.admin,
      pin: pin,
      recovery: recovery,
    );
  }, context: 'insertFirstAdmin');

  Future<User> insertAssistant({
    required String name,
    required HashedSecret pin,
  }) => transaction(
    () =>
        _insert(name: name, role: UserRole.assistant, pin: pin, recovery: null),
    context: 'insertAssistant',
  );

  Future<void> updatePin(String userId, HashedSecret pin) =>
      transaction(() async {
        final now = _now();
        final updated =
            await (database.update(
              database.usersTable,
            )..where((u) => u.id.equals(userId) & u.deletedAt.isNull())).write(
              UsersTableCompanion(
                pinHash: Value(pin.hash),
                pinSalt: Value(pin.salt),
                // A PIN set by the administrator ends any wait — BR-117.
                failedPinAttempts: const Value(0),
                pinLockedUntil: const Value(null),
                updatedAt: Value(now),
              ),
            );
        if (updated == 0) throw _missing('updatePin');
        await _writeOutbox(userId, 'update');
      }, context: 'updatePin');

  /// BR-116, in one transaction: the new PIN and the new recovery code land
  /// together, or neither does.
  Future<User> updateAdminCredentials(
    String userId, {
    required HashedSecret pin,
    required HashedSecret recovery,
  }) => transaction(() async {
    final now = _now();
    await (database.update(
      database.usersTable,
    )..where((u) => u.id.equals(userId) & u.deletedAt.isNull())).write(
      UsersTableCompanion(
        pinHash: Value(pin.hash),
        pinSalt: Value(pin.salt),
        recoveryHash: Value(recovery.hash),
        recoverySalt: Value(recovery.salt),
        // A recovered PIN ends any wait — BR-117.
        failedPinAttempts: const Value(0),
        pinLockedUntil: const Value(null),
        updatedAt: Value(now),
      ),
    );
    await _writeOutbox(userId, 'update');
    return _toUser(await _byId(userId));
  }, context: 'updateAdminCredentials');

  /// INV-24: deactivating the last active administrator is refused here, inside
  /// the transaction, where the count cannot change underneath the check.
  Future<void> setActive(String userId, {required bool isActive}) =>
      transaction(() async {
        final row = await _byId(userId);
        if (!isActive && row.role == UserRole.admin.name && row.isActive) {
          final users = database.usersTable;
          final otherActiveAdmins =
              await (database.selectOnly(users)
                    ..addColumns([users.id.count()])
                    ..where(
                      users.role.equals(UserRole.admin.name) &
                          users.isActive.equals(true) &
                          users.deletedAt.isNull() &
                          users.id.equals(userId).not(),
                    ))
                  .map((r) => r.read(users.id.count()) ?? 0)
                  .getSingle();
          if (otherActiveAdmins == 0) {
            throw const AppError.business(
              message: UsersStrings.lastActiveAdmin,
              code: 'INV-24',
              context: 'setActive',
            );
          }
        }
        await (database.update(
          database.usersTable,
        )..where((u) => u.id.equals(userId))).write(
          UsersTableCompanion(
            isActive: Value(isActive),
            updatedAt: Value(_now()),
          ),
        );
        await _writeOutbox(userId, 'update');
      }, context: 'setActive');

  Future<User> _insert({
    required String name,
    required UserRole role,
    required HashedSecret pin,
    required HashedSecret? recovery,
  }) async {
    final now = _now();
    final row = await database
        .into(database.usersTable)
        .insertReturning(
          UsersTableCompanion.insert(
            name: name,
            role: role.name,
            pinHash: pin.hash,
            pinSalt: pin.salt,
            recoveryHash: Value(recovery?.hash),
            recoverySalt: Value(recovery?.salt),
            createdAt: now,
            updatedAt: now,
          ),
        );
    await _writeOutbox(row.id, 'insert');
    return _toUser(row);
  }

  Future<UsersTableData?> _liveRow(String userId) =>
      (database.select(database.usersTable)
            ..where((u) => u.id.equals(userId) & u.deletedAt.isNull()))
          .getSingleOrNull();

  Future<UsersTableData> _byId(String userId) async {
    final row = await _liveRow(userId);
    if (row == null) throw _missing('byId');
    return row;
  }

  static const AppError _wrongPin = AppError.business(
    message: UsersStrings.wrongPin,
    code: 'BR-111',
    context: 'checkPin',
  );

  static AppError _waitFor(Duration remaining) => AppError.business(
    message: AppStrings.replace(UsersStrings.pinLocked, {
      'wait': PinAttemptRules.describe(remaining),
    }),
    code: 'BR-117',
    context: 'checkPin',
  );

  /// The payload carries what a remote copy could need — never the hashes.
  Future<void> _writeOutbox(String userId, String operation) async {
    final row = await _byId(userId);
    await _outbox.write(
      entity: 'users',
      entityId: userId,
      operation: operation,
      payload: {
        'id': row.id,
        'name': row.name,
        'role': row.role,
        'isActive': row.isActive,
        'createdAt': row.createdAt,
        'updatedAt': row.updatedAt,
        'deletedAt': row.deletedAt,
      },
    );
  }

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
