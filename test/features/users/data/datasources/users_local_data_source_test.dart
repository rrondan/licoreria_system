import 'dart:convert';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/user_role.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/data/datasources/users_local_data_source.dart';

import '../../../../support/test_database.dart';

const _pin = (hash: r'pbkdf2-sha256$1$cGlu', salt: 'c2FsdA==');
const _recovery = (hash: r'pbkdf2-sha256$1$cmVj', salt: 'c2FsdDI=');

void main() {
  late AppDatabase db;
  late UsersLocalDataSource dataSource;

  setUp(() {
    db = openTestDatabase();
    dataSource = UsersLocalDataSource(db);
  });

  tearDown(() => db.close());

  group('the first administrator', () {
    test('should be created with her recovery pair when there are no users',
        () async {
      // Act
      final admin = await dataSource.insertFirstAdmin(
        name: 'Rosa',
        pin: _pin,
        recovery: _recovery,
      );

      // Assert
      expect(admin.role, UserRole.admin);
      final stored = await dataSource.findCredentials(admin.id);
      expect(stored?.pin, _pin);
      expect(stored?.recovery, _recovery);
    });

    test('INV-24: should be refused once any user exists, so the setup screen '
        'cannot mint a second administrator', () async {
      // Arrange
      await dataSource.insertFirstAdmin(
        name: 'Rosa',
        pin: _pin,
        recovery: _recovery,
      );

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
    test('INV-24: rejects deactivating the last active administrator',
        () async {
      // Arrange
      final admin = await dataSource.insertFirstAdmin(
        name: 'Rosa',
        pin: _pin,
        recovery: _recovery,
      );

      // Act
      Future<void> deactivate() =>
          dataSource.setActive(admin.id, isActive: false);

      // Assert
      await expectLater(
        deactivate,
        throwsA(isA<AppError>().having((e) => e.code, 'code', 'INV-24')),
      );
      final stored = await dataSource.findCredentials(admin.id);
      expect(stored?.user.isActive, isTrue);
    });

    test('should deactivate and reactivate an assistant', () async {
      // Arrange
      await dataSource.insertFirstAdmin(
        name: 'Rosa',
        pin: _pin,
        recovery: _recovery,
      );
      final assistant = await dataSource.insertAssistant(
        name: 'Luis',
        pin: _pin,
      );

      // Act
      await dataSource.setActive(assistant.id, isActive: false);
      final inactive = await dataSource.findCredentials(assistant.id);
      await dataSource.setActive(assistant.id, isActive: true);
      final active = await dataSource.findCredentials(assistant.id);

      // Assert
      expect(inactive?.user.isActive, isFalse);
      expect(active?.user.isActive, isTrue);
    });
  });

  test('INV-25: rejects an assistant with a recovery code', () async {
    // Act
    Future<void> insert() => db
        .into(db.usersTable)
        .insert(
          UsersTableCompanion.insert(
            name: 'Luis',
            role: 'assistant',
            pinHash: _pin.hash,
            pinSalt: _pin.salt,
            recoveryHash: Value(_recovery.hash),
            recoverySalt: Value(_recovery.salt),
            createdAt: 1,
            updatedAt: 1,
          ),
        );

    // Assert
    await expectLater(
      insert,
      throwsA(
        isA<SqliteException>().having(
          (e) => e.extendedResultCode,
          'extendedResultCode',
          275,
        ),
      ),
    );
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

  test('BR-116: replaces the PIN and the recovery pair together', () async {
    // Arrange
    final admin = await dataSource.insertFirstAdmin(
      name: 'Rosa',
      pin: _pin,
      recovery: _recovery,
    );
    const newPin = (hash: r'pbkdf2-sha256$1$bmV3', salt: 'bmV3');
    const newRecovery = (hash: r'pbkdf2-sha256$1$bmV3cg==', salt: 'bmV3cg==');

    // Act
    await dataSource.updateAdminCredentials(
      admin.id,
      pin: newPin,
      recovery: newRecovery,
    );

    // Assert
    final stored = await dataSource.findCredentials(admin.id);
    expect(stored?.pin, newPin);
    expect(stored?.recovery, newRecovery);
  });

  test('should write outbox payloads that never carry a hash or a salt',
      () async {
    // Arrange
    final admin = await dataSource.insertFirstAdmin(
      name: 'Rosa',
      pin: _pin,
      recovery: _recovery,
    );
    await dataSource.updatePin(admin.id, _pin);

    // Act
    final rows = await db.select(db.syncOutboxTable).get();

    // Assert
    // The data model: the four credential columns never travel to Supabase.
    expect(rows, hasLength(2));
    for (final row in rows) {
      expect(row.entity, 'users');
      final payload = jsonDecode(row.payload) as Map<String, Object?>;
      expect(payload.keys, isNot(contains('pinHash')));
      expect(payload.keys, isNot(contains('pinSalt')));
      expect(payload.keys, isNot(contains('recoveryHash')));
      expect(payload.keys, isNot(contains('recoverySalt')));
      expect(row.payload, isNot(contains(_pin.hash)));
    }
  });

  test('should find no credentials for an unknown user', () async {
    expect(await dataSource.findCredentials('nobody'), isNull);
  });
}
