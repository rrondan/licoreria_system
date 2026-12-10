import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/user.dart';
import 'package:licoreria_system/core/auth/user_role.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/datasources/base_local_data_source.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/data/security/credential_hasher.dart';

/// A row's credentials, as they leave the database for verification and go no
/// further than the repository.
typedef StoredCredentials = ({
  User user,
  HashedSecret pin,
  HashedSecret? recovery,
});

/// Reads and writes `users` — ADR-0036.
///
/// Hashing is not done here: this class stores and returns hashes it is handed,
/// and the repository decides what to hash. What *is* done here is every rule that
/// needs the whole table inside one transaction: INV-24 and "the first
/// administrator only when there are no users".
///
/// The outbox payload for a user **leaves out the four credential columns**: the
/// data model says they never travel to Supabase in Phase 6, and the cheapest
/// place to guarantee it is the only place that writes the payload.
@lazySingleton
class UsersLocalDataSource extends BaseLocalDataSource {
  const UsersLocalDataSource(super.database);

  Stream<List<User>> watchUsers() {
    final users = database.usersTable;
    final query = database.select(users)
      ..where((row) => row.deletedAt.isNull())
      // `'admin' < 'assistant'`: administrators first, without a CASE.
      ..orderBy([
        (row) => OrderingTerm(expression: row.role),
        (row) => OrderingTerm(expression: row.name.collate(Collate.noCase)),
      ]);
    return query.watch().map((rows) => rows.map(_toUser).toList());
  }

  Future<StoredCredentials?> findCredentials(String userId) => guard(() async {
    final row =
        await (database.select(database.usersTable)
              ..where((u) => u.id.equals(userId) & u.deletedAt.isNull()))
            .getSingleOrNull();
    return row == null ? null : _toCredentials(row);
  }, context: 'findCredentials');

  /// Every live administrator holding a recovery code, for BR-116. There is
  /// usually one; the code is matched against each.
  Future<List<StoredCredentials>> findAdminsWithRecovery() => guard(() async {
    final rows =
        await (database.select(database.usersTable)..where(
              (u) =>
                  u.role.equals(UserRole.admin.name) &
                  u.deletedAt.isNull() &
                  u.recoveryHash.isNotNull(),
            ))
            .get();
    return rows.map(_toCredentials).toList();
  }, context: 'findAdminsWithRecovery');

  /// The first user of the system. Refused, inside the transaction, when any
  /// user exists — including a deleted one, so an emptied table cannot be
  /// mistaken for a fresh install.
  Future<User> insertFirstAdmin({
    required String name,
    required HashedSecret pin,
    required HashedSecret recovery,
  }) => transaction(() async {
    final existing = await database.usersTable.count().getSingle();
    if (existing > 0) {
      throw const AppError.business(
        message: UsersStrings.usersAlreadyExist,
        code: 'INV-24',
        context: 'insertFirstAdmin',
      );
    }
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

  Future<UsersTableData> _byId(String userId) async {
    final row =
        await (database.select(database.usersTable)
              ..where((u) => u.id.equals(userId) & u.deletedAt.isNull()))
            .getSingleOrNull();
    if (row == null) throw _missing('byId');
    return row;
  }

  /// The payload carries what a remote copy could need — never the hashes.
  Future<void> _writeOutbox(String userId, String operation) async {
    final row = await _byId(userId);
    await database
        .into(database.syncOutboxTable)
        .insert(
          SyncOutboxTableCompanion.insert(
            entity: 'users',
            entityId: userId,
            operation: operation,
            payload: jsonEncode({
              'id': row.id,
              'name': row.name,
              'role': row.role,
              'isActive': row.isActive,
              'createdAt': row.createdAt,
              'updatedAt': row.updatedAt,
              'deletedAt': row.deletedAt,
            }),
            createdAt: _now(),
          ),
        );
  }

  static AppError _missing(String context) =>
      AppErrorFactories.persistenceMissingReference(
        code: 'users',
        context: context,
      );

  static int _now() => DateTime.now().toUtc().millisecondsSinceEpoch;

  static User _toUser(UsersTableData row) => User(
    id: row.id,
    name: row.name,
    role: UserRole.fromName(row.role),
    isActive: row.isActive,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
    deletedAt: row.deletedAt,
  );

  static StoredCredentials _toCredentials(UsersTableData row) => (
    user: _toUser(row),
    pin: (hash: row.pinHash, salt: row.pinSalt),
    recovery: switch ((row.recoveryHash, row.recoverySalt)) {
      (final String hash, final String salt) => (hash: hash, salt: salt),
      _ => null,
    },
  );
}
