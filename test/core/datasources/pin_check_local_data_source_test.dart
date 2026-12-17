import 'package:drift/drift.dart' hide isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/credential_hasher.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/datasources/pin_check_local_data_source.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/clock.dart';
import 'package:licoreria_system/features/users/data/datasources/users_local_data_source.dart';

import '../../support/test_database.dart';

const _pin = (hash: r'pbkdf2-sha256$1$cGlu', salt: 'c2FsdA==');
const _recovery = (hash: r'pbkdf2-sha256$1$cmVj', salt: 'c2FsdDI=');

/// The hasher's check, stood in for: right when the stored secret is [secret].
Future<bool> Function(HashedSecret) _is(HashedSecret secret) =>
    (stored) async => stored == secret;

Future<bool> _never(HashedSecret stored) async => false;

Matcher _refusedWith(String code) =>
    throwsA(isA<AppError>().having((e) => e.code, 'code', code));

/// The PIN check that sign-in and the purchase's authorization share (BR-111,
/// BR-117). The users are written by the users datasource, as the app does.
void main() {
  late AppDatabase db;
  late UsersLocalDataSource users;
  late PinCheckLocalDataSource dataSource;

  setUp(() {
    db = openTestDatabase();
    const clock = Clock();
    users = UsersLocalDataSource(db, clock, OutboxWriter(db, clock));
    dataSource = PinCheckLocalDataSource(db, clock);
  });

  tearDown(() => db.close());

  Future<UsersTableData> row(String id) =>
      (db.select(db.usersTable)..where((u) => u.id.equals(id))).getSingle();

  Future<String> firstAdmin() async => (await users.insertFirstAdmin(
    name: 'Rosa',
    pin: _pin,
    recovery: _recovery,
  )).id;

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
      final assistant = await users.insertAssistant(name: 'Luis', pin: _pin);
      await users.setActive(assistant.id, isActive: false);

      // Act & Assert
      await expectLater(
        () => dataSource.checkPin(assistant.id, matches: _is(_pin)),
        throwsA(
          isA<AppError>().having(
            (e) => e.message,
            'message',
            AppStrings.userInactive,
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
              AppStrings.wrongPin,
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
}
