import 'package:drift/drift.dart' hide isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/administrator_pin.dart';
import 'package:licoreria_system/core/auth/credential_hasher.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/datasources/pin_check_local_data_source.dart';
import 'package:licoreria_system/features/users/data/datasources/users_local_data_source.dart';

import '../../support/fake_clock.dart';
import '../../support/test_database.dart';

/// BR-115: the administrator types her PIN so the assistant can record one
/// purchase. The PIN is checked by sign-in's own check (BR-111, BR-117), on a
/// real database, so a wrong one counts towards her wait as it would there.
void main() {
  late AppDatabase db;
  late FakeClock clock;
  late CredentialHasher hasher;
  late UsersLocalDataSource users;
  late AdministratorPin administratorPin;

  setUp(() {
    db = openTestDatabase();
    clock = FakeClock();
    hasher = CredentialHasher.forTesting();
    users = UsersLocalDataSource(db, clock, OutboxWriter(db, clock));
    administratorPin = AdministratorPin(
      PinCheckLocalDataSource(db, clock),
      hasher,
    );
  });

  tearDown(() => db.close());

  Future<UsersTableData> row(String id) =>
      (db.select(db.usersTable)..where((u) => u.id.equals(id))).getSingle();

  Future<String> firstAdmin({String pin = '1234'}) async =>
      (await users.insertFirstAdmin(
        name: 'Rosa',
        pin: await hasher.hash(pin),
        recovery: await hasher.hash('ABCD2345EFGH'),
      )).id;

  group('authorize', () {
    test('BR-115: a right PIN gives an authorization holding the '
        "administrator's id, and leaves her count at 0", () async {
      // Arrange
      final admin = await firstAdmin();

      // Act
      final result = await administratorPin.authorize(
        administratorId: admin,
        pin: '1234',
      );

      // Assert
      expect(result.dataOrNull?.administratorId, admin);
      expect(result.dataOrNull?.administratorName, 'Rosa');
      expect((await row(admin)).failedPinAttempts, 0);
    });

    test(
      'BR-117: a wrong PIN is refused and counts towards her wait',
      () async {
        // Arrange
        final admin = await firstAdmin();

        // Act
        final result = await administratorPin.authorize(
          administratorId: admin,
          pin: '9999',
        );

        // Assert
        expect(result.errorOrNull?.message, AppStrings.wrongPin);
        expect((await row(admin)).failedPinAttempts, 1);
      },
    );

    test('BR-117: after five wrong PINs she waits, and the PIN is not even '
        'checked until the wait ends', () async {
      // Arrange
      final admin = await firstAdmin();
      for (var i = 0; i < 4; i++) {
        await administratorPin.authorize(administratorId: admin, pin: '9999');
      }

      // Act
      final fifth = await administratorPin.authorize(
        administratorId: admin,
        pin: '9999',
      );
      clock.current = clock.current.add(const Duration(seconds: 10));
      final rightDuringWait = await administratorPin.authorize(
        administratorId: admin,
        pin: '1234',
      );

      // Assert
      expect(fifth.errorOrNull?.code, 'BR-117');
      expect(
        fifth.errorOrNull?.message,
        AppStrings.replace(AppStrings.pinLocked, {'wait': '30 s'}),
      );
      expect(rightDuringWait.errorOrNull?.code, 'BR-117');
      expect(
        rightDuringWait.errorOrNull?.message,
        AppStrings.replace(AppStrings.pinLocked, {'wait': '20 s'}),
      );
      expect((await row(admin)).failedPinAttempts, 5);
    });

    test(
      'BR-117: a right PIN after wrong ones puts her count back to 0',
      () async {
        // Arrange
        final admin = await firstAdmin();
        for (var i = 0; i < 3; i++) {
          await administratorPin.authorize(administratorId: admin, pin: '9999');
        }

        // Act
        final result = await administratorPin.authorize(
          administratorId: admin,
          pin: '1234',
        );

        // Assert
        expect(result.dataOrNull?.administratorId, admin);
        expect((await row(admin)).failedPinAttempts, 0);
      },
    );

    test("BR-115: an assistant's own PIN authorizes nothing", () async {
      // Arrange
      await firstAdmin();
      final assistant = await users.insertAssistant(
        name: 'Luis',
        pin: await hasher.hash('5678'),
      );

      // Act
      final result = await administratorPin.authorize(
        administratorId: assistant.id,
        pin: '5678',
      );

      // Assert
      expect(result.errorOrNull?.message, AppStrings.needsAdministrator);
    });
  });

  group('activeAdministrator', () {
    test('should give the active administrator, never the assistant nor an '
        'inactive administrator', () async {
      // Arrange
      // The inactive one is created first, so taking the first row would
      // pick her.
      final inactive = await firstAdmin();
      final assistant = await users.insertAssistant(
        name: 'Luis',
        pin: await hasher.hash('5678'),
      );
      await db
          .into(db.usersTable)
          .insert(
            UsersTableCompanion.insert(
              id: const Value('user-active-admin'),
              name: 'Carmen',
              role: 'admin',
              pinHash: 'h',
              pinSalt: 's',
              createdAt: tenAm.millisecondsSinceEpoch + 1,
              updatedAt: tenAm.millisecondsSinceEpoch + 1,
            ),
          );
      await users.setActive(inactive, isActive: false);

      // Act
      final result = await administratorPin.activeAdministrator();

      // Assert
      expect(result.dataOrNull?.id, 'user-active-admin');
      expect(result.dataOrNull?.name, 'Carmen');
      expect(result.dataOrNull?.id, isNot(assistant.id));
    });
  });
}
