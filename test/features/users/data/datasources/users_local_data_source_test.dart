import 'dart:convert';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/user_role.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/clock.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/data/datasources/users_local_data_source.dart';
import 'package:licoreria_system/features/users/data/security/credential_hasher.dart';

import '../../../../support/fake_clock.dart';
import '../../../../support/test_database.dart';

const _pin = (hash: r'pbkdf2-sha256$1$cGlu', salt: 'c2FsdA==');
const _recovery = (hash: r'pbkdf2-sha256$1$cmVj', salt: 'c2FsdDI=');

/// The hasher's check, stood in for: right when the stored secret is [secret].
Future<bool> Function(HashedSecret) _is(HashedSecret secret) =>
    (stored) async => stored == secret;

Future<bool> _never(HashedSecret stored) async => false;

/// The datasource over [db], reading the time from [clock].
UsersLocalDataSource _dataSourceOn(AppDatabase db, Clock clock) =>
    UsersLocalDataSource(db, clock, OutboxWriter(db, clock));

Matcher _refusedWith(String code) =>
    throwsA(isA<AppError>().having((e) => e.code, 'code', code));

void main() {
  late AppDatabase db;
  late UsersLocalDataSource dataSource;

  setUp(() {
    db = openTestDatabase();
    dataSource = _dataSourceOn(db, const Clock());
  });

  tearDown(() => db.close());

  Future<UsersTableData> row(String id) =>
      (db.select(db.usersTable)..where((u) => u.id.equals(id))).getSingle();

  Future<String> firstAdmin() async => (await dataSource.insertFirstAdmin(
    name: 'Rosa',
    pin: _pin,
    recovery: _recovery,
  )).id;

  test('D11: should stamp the row and its outbox entry with the injected '
      'clock', () async {
    // Arrange
    final timed = _dataSourceOn(db, FakeClock());

    // Act
    final admin = await timed.insertFirstAdmin(
      name: 'Rosa',
      pin: _pin,
      recovery: _recovery,
    );

    // Assert
    expect((await row(admin.id)).createdAt, tenAm.millisecondsSinceEpoch);
    final entry = await db.select(db.syncOutboxTable).getSingle();
    expect(entry.entityId, admin.id);
    expect(entry.createdAt, tenAm.millisecondsSinceEpoch);
  });

  group('the first administrator', () {
    test(
      'should be created with her recovery pair when there are no users',
      () async {
        // Act
        final admin = await dataSource.insertFirstAdmin(
          name: 'Rosa',
          pin: _pin,
          recovery: _recovery,
        );

        // Assert
        expect(admin.role, UserRole.admin);
        final stored = await row(admin.id);
        expect((hash: stored.pinHash, salt: stored.pinSalt), _pin);
        expect((
          hash: stored.recoveryHash,
          salt: stored.recoverySalt,
        ), _recovery);
      },
    );

    test('INV-24: should be refused once any user exists, so the setup screen '
        'cannot mint a second administrator', () async {
      // Arrange
      await firstAdmin();

      // Act
      Future<void> again() => dataSource.insertFirstAdmin(
        name: 'Intrusa',
        pin: _pin,
        recovery: _recovery,
      );

      // Assert
      await expectLater(
        again,
        throwsA(
          isA<AppError>().having(
            (e) => e.message,
            'message',
            UsersStrings.usersAlreadyExist,
          ),
        ),
      );
    });
  });

  group('INV-24 — at least one active administrator', () {
    test(
      'INV-24: rejects deactivating the last active administrator',
      () async {
        // Arrange
        final admin = await firstAdmin();

        // Act
        Future<void> deactivate() =>
            dataSource.setActive(admin, isActive: false);

        // Assert
        await expectLater(deactivate, _refusedWith('INV-24'));
        expect((await row(admin)).isActive, isTrue);
      },
    );

    test('should deactivate and reactivate an assistant', () async {
      // Arrange
      await firstAdmin();
      final assistant = await dataSource.insertAssistant(
        name: 'Luis',
        pin: _pin,
      );

      // Act
      await dataSource.setActive(assistant.id, isActive: false);
      final inactive = await row(assistant.id);
      await dataSource.setActive(assistant.id, isActive: true);
      final active = await row(assistant.id);

      // Assert
      expect(inactive.isActive, isFalse);
      expect(active.isActive, isTrue);
    });
  });

  group('INV-25 — an assistant holds no recovery code', () {
    // PR #5 review S12: the first CHECK was the only one tested.
    Future<void> insert({
      String role = 'assistant',
      String? recoveryHash,
      String? recoverySalt,
    }) => db
        .into(db.usersTable)
        .insert(
          UsersTableCompanion.insert(
            name: 'Luis',
            role: role,
            pinHash: _pin.hash,
            pinSalt: _pin.salt,
            recoveryHash: Value(recoveryHash),
            recoverySalt: Value(recoverySalt),
            createdAt: 1,
            updatedAt: 1,
          ),
        );

    final rejected = throwsA(
      isA<SqliteException>().having(
        (e) => e.extendedResultCode,
        'extendedResultCode',
        275, // SQLITE_CONSTRAINT_CHECK
      ),
    );

    test('INV-25: rejects an assistant with a recovery code', () async {
      await expectLater(
        () =>
            insert(recoveryHash: _recovery.hash, recoverySalt: _recovery.salt),
        rejected,
      );
    });

    test('INV-25: rejects a recovery hash without its salt', () async {
      await expectLater(
        () => insert(role: 'admin', recoveryHash: _recovery.hash),
        rejected,
      );
    });

    test('INV-25: rejects a recovery salt without its hash', () async {
      await expectLater(
        () => insert(role: 'admin', recoverySalt: _recovery.salt),
        rejected,
      );
    });

    test('BR-110: rejects a role that is neither of the two', () async {
      await expectLater(() => insert(role: 'owner'), rejected);
    });
  });

  group('checkPin — BR-111 and BR-117', () {
    test('should return the user for the right PIN', () async {
      // Arrange
      final admin = await firstAdmin();

      // Act
      final user = await dataSource.checkPin(admin, matches: _is(_pin));

      // Assert
      expect(user.id, admin);
    });

    test('BR-111: an unknown user reads like a wrong PIN', () async {
      await expectLater(
        () => dataSource.checkPin('nobody', matches: _is(_pin)),
        _refusedWith('BR-111'),
      );
    });

    test('BR-111: refuses an inactive user even with the right PIN', () async {
      // Arrange
      await firstAdmin();
      final assistant = await dataSource.insertAssistant(
        name: 'Luis',
        pin: _pin,
      );
      await dataSource.setActive(assistant.id, isActive: false);

      // Act & Assert
      await expectLater(
        () => dataSource.checkPin(assistant.id, matches: _is(_pin)),
        throwsA(
          isA<AppError>().having(
            (e) => e.message,
            'message',
            UsersStrings.userInactive,
          ),
        ),
      );
    });

    test('BR-117: counts four wrong PINs without making her wait', () async {
      // Arrange
      final admin = await firstAdmin();

      // Act
      for (var i = 0; i < 4; i++) {
        await expectLater(
          () => dataSource.checkPin(admin, matches: _never),
          throwsA(
            isA<AppError>().having(
              (e) => e.message,
              'message',
              UsersStrings.wrongPin,
            ),
          ),
        );
      }

      // Assert
      final stored = await row(admin);
      expect(stored.failedPinAttempts, 4);
      expect(stored.pinLockedUntil, isNull);
    });

    test('BR-117: the fifth wrong PIN makes her wait 30 s', () async {
      // Arrange
      final admin = await firstAdmin();
      for (var i = 0; i < 4; i++) {
        await expectLater(
          () => dataSource.checkPin(admin, matches: _never),
          _refusedWith('BR-111'),
        );
      }
      final before = DateTime.now().toUtc().millisecondsSinceEpoch;

      // Act & Assert
      await expectLater(
        () => dataSource.checkPin(admin, matches: _never),
        throwsA(
          isA<AppError>()
              .having((e) => e.code, 'code', 'BR-117')
              .having((e) => e.message, 'message', contains('30 s')),
        ),
      );
      final stored = await row(admin);
      expect(stored.failedPinAttempts, 5);
      expect(
        stored.pinLockedUntil,
        inInclusiveRange(before + 30000, before + 31000),
      );
    });

    test(
      'BR-117: during the wait, not even the right PIN is checked',
      () async {
        // Arrange
        final admin = await firstAdmin();
        final later = DateTime.now().toUtc().millisecondsSinceEpoch + 60000;
        await (db.update(
          db.usersTable,
        )..where((u) => u.id.equals(admin))).write(
          UsersTableCompanion(
            failedPinAttempts: const Value(5),
            pinLockedUntil: Value(later),
          ),
        );
        var checked = false;

        // Act
        Future<void> attempt() => dataSource.checkPin(
          admin,
          matches: (stored) async => checked = true,
        );

        // Assert
        await expectLater(attempt, _refusedWith('BR-117'));
        expect(checked, isFalse);
        expect((await row(admin)).failedPinAttempts, 5);
      },
    );

    test(
      'BR-117: after the wait, the right PIN signs in and clears the count',
      () async {
        // Arrange
        final admin = await firstAdmin();
        await (db.update(
          db.usersTable,
        )..where((u) => u.id.equals(admin))).write(
          const UsersTableCompanion(
            failedPinAttempts: Value(5),
            pinLockedUntil: Value(1),
          ),
        );

        // Act
        final user = await dataSource.checkPin(admin, matches: _is(_pin));

        // Assert
        expect(user.id, admin);
        final stored = await row(admin);
        expect(stored.failedPinAttempts, 0);
        expect(stored.pinLockedUntil, isNull);
      },
    );

    test('BR-117: a wrong PIN after the wait doubles it', () async {
      // Arrange
      final admin = await firstAdmin();
      await (db.update(db.usersTable)..where((u) => u.id.equals(admin))).write(
        const UsersTableCompanion(
          failedPinAttempts: Value(5),
          pinLockedUntil: Value(1),
        ),
      );

      // Act & Assert
      await expectLater(
        () => dataSource.checkPin(admin, matches: _never),
        throwsA(
          isA<AppError>().having((e) => e.message, 'message', contains('60 s')),
        ),
      );
      expect((await row(admin)).failedPinAttempts, 6);
    });

    test('BR-117: a PIN set by the administrator ends the wait', () async {
      // Arrange
      final admin = await firstAdmin();
      await (db.update(db.usersTable)..where((u) => u.id.equals(admin))).write(
        const UsersTableCompanion(
          failedPinAttempts: Value(7),
          pinLockedUntil: Value(9999999999999),
        ),
      );

      // Act
      await dataSource.updatePin(admin, _pin);

      // Assert
      final stored = await row(admin);
      expect(stored.failedPinAttempts, 0);
      expect(stored.pinLockedUntil, isNull);
    });

    test(
      'BR-117: counting a wrong PIN writes no outbox row and no updated_at',
      () async {
        // Arrange
        final admin = await firstAdmin();
        final outboxBefore = await db.select(db.syncOutboxTable).get();
        final updatedAt = (await row(admin)).updatedAt;

        // Act
        await expectLater(
          () => dataSource.checkPin(admin, matches: _never),
          _refusedWith('BR-111'),
        );

        // Assert
        // Local state: it never travels to Supabase.
        expect(
          await db.select(db.syncOutboxTable).get(),
          hasLength(outboxBefore.length),
        );
        expect((await row(admin)).updatedAt, updatedAt);
      },
    );
  });

  group('findAdminByRecoveryCode — BR-116', () {
    test('should find the administrator whose code matches', () async {
      // Arrange
      final admin = await firstAdmin();

      // Act
      final found = await dataSource.findAdminByRecoveryCode(
        matches: _is(_recovery),
      );

      // Assert
      expect(found.id, admin);
    });

    test('should refuse a code that matches nobody', () async {
      // Arrange
      await firstAdmin();

      // Act & Assert
      await expectLater(
        () => dataSource.findAdminByRecoveryCode(matches: _never),
        _refusedWith('BR-116'),
      );
    });

    test('should skip an inactive administrator — PR #5 review S2', () async {
      // Arrange
      // A second administrator, so INV-24 lets the first be deactivated.
      final first = await firstAdmin();
      await db
          .into(db.usersTable)
          .insert(
            UsersTableCompanion.insert(
              name: 'Otra',
              role: 'admin',
              pinHash: _pin.hash,
              pinSalt: _pin.salt,
              recoveryHash: const Value(r'pbkdf2-sha256$1$b3Rybw=='),
              recoverySalt: const Value('b3Rybw=='),
              createdAt: 1,
              updatedAt: 1,
            ),
          );
      await dataSource.setActive(first, isActive: false);

      // Act & Assert
      // Her code still matches, but recovering would sign in a deactivated
      // administrator.
      await expectLater(
        () => dataSource.findAdminByRecoveryCode(matches: _is(_recovery)),
        _refusedWith('BR-116'),
      );
    });
  });

  test('should list administrators first, inactive users included', () async {
    // Arrange
    final admin = await dataSource.insertFirstAdmin(
      name: 'Zoila',
      pin: _pin,
      recovery: _recovery,
    );
    final assistant = await dataSource.insertAssistant(name: 'Ana', pin: _pin);
    await dataSource.setActive(assistant.id, isActive: false);

    // Act
    final users = await dataSource.watchUsers().first;

    // Assert
    expect(users.map((u) => u.id), [admin.id, assistant.id]);
    expect(users.last.isActive, isFalse);
  });

  test('should put a name with an accent in its place, not after Z', () async {
    // Arrange
    await dataSource.insertFirstAdmin(
      name: 'Rosa',
      pin: _pin,
      recovery: _recovery,
    );
    for (final name in ['Zoila', 'Ángela', 'beto']) {
      await dataSource.insertAssistant(name: name, pin: _pin);
    }

    // Act
    final users = await dataSource.watchUsers().first;

    // Assert — the administrator first, whatever the name.
    expect(users.map((u) => u.name), ['Rosa', 'Ángela', 'beto', 'Zoila']);
  });

  test('BR-116: replaces the PIN and the recovery pair together, and ends any '
      'wait', () async {
    // Arrange
    final admin = await firstAdmin();
    await (db.update(db.usersTable)..where((u) => u.id.equals(admin))).write(
      const UsersTableCompanion(
        failedPinAttempts: Value(6),
        pinLockedUntil: Value(9999999999999),
      ),
    );
    const newPin = (hash: r'pbkdf2-sha256$1$bmV3', salt: 'bmV3');
    const newRecovery = (hash: r'pbkdf2-sha256$1$bmV3cg==', salt: 'bmV3cg==');

    // Act
    await dataSource.updateAdminCredentials(
      admin,
      pin: newPin,
      recovery: newRecovery,
    );

    // Assert
    final stored = await row(admin);
    expect((hash: stored.pinHash, salt: stored.pinSalt), newPin);
    expect((hash: stored.recoveryHash, salt: stored.recoverySalt), newRecovery);
    expect(stored.failedPinAttempts, 0);
    expect(stored.pinLockedUntil, isNull);
  });

  test('PR #9 review S4: should write outbox payloads with exactly the '
      'columns that may travel', () async {
    // Arrange
    final admin = await firstAdmin();
    await dataSource.updatePin(admin, _pin);

    // Act
    final rows = await db.select(db.syncOutboxTable).get();

    // Assert
    // The data model: the credential columns and BR-117's two never travel to
    // Supabase.
    expect(rows, hasLength(2));
    for (final row in rows) {
      expect(row.entity, 'users');
      final payload = jsonDecode(row.payload) as Map<String, Object?>;
      // An allowlist, not a list of what is forbidden: a column added to
      // `users` reaches the payload only by a deliberate change here.
      expect(payload.keys.toSet(), {
        'id',
        'name',
        'role',
        'isActive',
        'createdAt',
        'updatedAt',
        'deletedAt',
      });
      expect(row.payload, isNot(contains(_pin.hash)));
    }
  });

  test('should find a user by id, without credentials', () async {
    // Arrange
    final admin = await firstAdmin();

    // Act
    final user = await dataSource.findUser(admin);

    // Assert
    expect(user.name, 'Rosa');
    expect(user.isAdmin, isTrue);
  });
}
