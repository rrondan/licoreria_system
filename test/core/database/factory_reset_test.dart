import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/factory_reset.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/database/seeds/demo_seed.dart';
import 'package:licoreria_system/core/database/seeds/regulatory_parameters.dart';
import 'package:licoreria_system/core/datasources/cash_session_local_data_source.dart';
import 'package:licoreria_system/core/datasources/tab_local_data_source.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/core/store/store_presence.dart';

import '../../support/cash_fixtures.dart';
import '../../support/fake_clock.dart';
import '../../support/test_database.dart';
import '../../support/user_fixtures.dart';

/// The step before handover: develop and demo with the seeds, reset, and the store
/// starts clean — `docs/domain/03-test-data.md`.
void main() {
  late AppDatabase db;
  late FactoryReset reset;

  setUp(() async {
    db = openTestDatabase();
    reset = FactoryReset(db, signedInAdmin(), StorePresence(isSetUp: true));
    await DemoSeed.apply(db);
  });

  tearDown(() => db.close());

  test('should empty every business table', () async {
    // Arrange — with a tab payment in the drawer, which points at its tab
    // movement.
    await db.customStatement(
      'INSERT INTO cash_sessions (id, created_at, updated_at, opened_at, '
      "opening_float, status, opened_by_user_id) SELECT 'session-1', 1, 1, "
      "$morning, 0, 'open', id FROM users WHERE role = 'admin'",
    );
    final clock = FakeClock();
    final outbox = OutboxWriter(db, clock);
    final debt = await (db.select(db.tabMovementsTable)..limit(1)).getSingle();
    final paymentId = await TabLocalDataSource(db, clock, outbox).recordPayment(
      customerId: debt.customerId,
      amount: 1000,
      method: PaymentMethod.cash,
      sessionId: 'session-1',
      userId: debt.userId,
      occurredAt: morning,
    );
    await CashSessionLocalDataSource(db, clock, outbox).recordTabPayment(
      sessionId: 'session-1',
      tabMovementId: paymentId,
      amount: 1000,
      userId: debt.userId,
      occurredAt: morning,
    );
    expect(await db.select(db.productsTable).get(), isNotEmpty);
    expect(await db.select(db.usersTable).get(), isNotEmpty);

    // Act
    await reset.run();

    // Assert
    expect(await db.select(db.storeTable).get(), isEmpty);
    // The demo users go: the shopkeeper creates her own administrator.
    expect(await db.select(db.usersTable).get(), isEmpty);
    expect(await db.select(db.categoriesTable).get(), isEmpty);
    expect(await db.select(db.productsTable).get(), isEmpty);
    expect(await db.select(db.packagingsTable).get(), isEmpty);
    expect(await db.select(db.packagingReturnablesTable).get(), isEmpty);
    expect(await db.select(db.customersTable).get(), isEmpty);
    expect(await db.select(db.tabMovementsTable).get(), isEmpty);
    expect(await db.select(db.cashMovementsTable).get(), isEmpty);
    expect(await db.select(db.suppliersTable).get(), isEmpty);
    expect(await db.select(db.stockMovementsTable).get(), isEmpty);
    expect(await db.select(db.printQueueTable).get(), isEmpty);
    expect(await db.select(db.syncOutboxTable).get(), isEmpty);
  });

  test('S3: should sign out whoever was at the counter — her user no longer '
      'exists, and nor does her store', () async {
    // Arrange
    final currentUser = signedInAdmin();
    final presence = StorePresence(isSetUp: true);

    // Act
    await FactoryReset(db, currentUser, presence).run();

    // Assert
    expect(currentUser.isSignedIn, isFalse);
    expect(presence.isSetUp, isFalse);
  });

  test('should preserve the regulatory parameters', () async {
    // Arrange & Act
    await reset.run();

    // Assert
    // They are the tax regime's data, not the store's (BR-53), and they survive
    // precisely because they were never business data.
    final parameters = await db.select(db.parametersTable).get();
    expect(parameters, hasLength(RegulatoryParameters.all.length));
    expect(
      parameters.firstWhere((p) => p.key == 'monthly_threshold_cat2').value,
      800000,
    );
  });

  test('should leave the store empty so the first-run wizard opens', () async {
    // Arrange & Act
    await reset.run();

    // Assert
    // The signal the app reads on launch. A half-filled store row would send the
    // shopkeeper into a POS configured with a developer's demo details.
    expect(await db.select(db.storeTable).get(), isEmpty);
  });

  test(
    'should keep the schema intact rather than dropping the tables',
    () async {
      // Arrange & Act
      await reset.run();

      // Assert
      // `03-test-data.md` says "drops all business tables"; dropping them would leave
      // `schemaVersion` recording v1 against a database with no tables — a state no
      // migration step describes and none could repair.
      final tables = await schemaObjectNames(db, 'table');
      expect(tables, contains('products'));
      expect(tables, contains('sales'));
      expect(
        await schemaObjectNames(db, 'index'),
        contains('idx_packaging_barcode'),
      );
    },
  );

  test('should let the demo seed run again afterwards', () async {
    // Arrange
    await reset.run();

    // Act
    final seeded = await DemoSeed.apply(db);

    // Assert
    // The practical proof that nothing was left behind: a leftover row would
    // either stop the seed or collide with the barcode index.
    expect(seeded, isTrue);
    expect(await db.select(db.productsTable).get(), hasLength(12));
  });

  test('should copy the database before destroying anything', () async {
    // Arrange
    final directory = await Directory.systemTemp.createTemp('reset_test');
    addTearDown(() => directory.deleteSync(recursive: true));
    final databaseFile = File('${directory.path}/licoreria.sqlite')
      ..writeAsBytesSync(List<int>.filled(200, 0));
    final backups = Directory('${directory.path}/backups');

    // Act
    final backup = await reset.run(
      databaseFile: databaseFile,
      backupsDirectory: backups,
    );

    // Assert
    // This is the only operation in the app that deliberately destroys data, so it
    // is also the one that most needs an undo.
    expect(backup, isNotNull);
    expect(backup!.existsSync(), isTrue);
    expect(backup.path, contains('pre-reset-'));
  });

  test('should still reset when there is no file to copy', () async {
    // Arrange & Act
    final backup = await reset.run();

    // Assert
    // An in-memory database has no file. The reset must not depend on the backup
    // succeeding to happen at all.
    expect(backup, isNull);
    expect(await db.select(db.productsTable).get(), isEmpty);
  });
}
