import 'package:drift/drift.dart' hide isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/store_cutoff.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/store/data/datasources/store_local_data_source.dart';
import 'package:licoreria_system/features/store/domain/entities/nrus_category.dart';

import '../../../../support/cash_fixtures.dart';
import '../../../../support/fake_clock.dart';
import '../../../../support/sales_fixtures.dart';
import '../../../../support/store_fixtures.dart';
import '../../../../support/test_database.dart';

/// The one row of `store`, against a real in-memory database.
void main() {
  late AppDatabase db;
  late FakeClock clock;
  late StoreLocalDataSource dataSource;

  setUp(() {
    db = openTestDatabase();
    clock = FakeClock();
    dataSource = StoreLocalDataSource(db, clock);
  });

  tearDown(() => db.close());

  Matcher refusedWith(String code) =>
      throwsA(isA<AppError>().having((e) => e.code, 'code', code));

  test('BR-121: should capture the store, and read it back', () async {
    // Arrange
    expect(await db.hasStore(), isFalse);
    expect(
      await dataSource.watchSettings().first,
      buildStoreSettings(),
      reason: 'before: no store, the default cutoff, the seeded thresholds',
    );
    final store = buildStore(
      nrusCategory: NrusCategory.category2,
      cutoffHour: 360,
    );

    // Act
    await dataSource.saveStore(store, isFirstRun: true);

    // Assert
    expect(await db.hasStore(), isTrue);
    expect(
      await dataSource.watchSettings().first,
      buildStoreSettings(store: store, cutoffHour: 360),
    );
  });

  test('BR-121: should correct the one row, and leave alone what the form '
      'does not show', () async {
    // Arrange
    await dataSource.saveStore(buildStore(), isFirstRun: true);
    await db
        .update(db.storeTable)
        .write(const StoreTableCompanion(discountEnabled: Value(true)));
    await insertTestUser(db);
    clock.current = tenAm.add(const Duration(hours: 1));

    // Act
    await dataSource.saveStore(
      buildStore(address: 'Jr. Inventado 456', phone: null),
      isFirstRun: false,
    );

    // Assert
    final row = await db.select(db.storeTable).getSingle();
    expect(row.address, 'Jr. Inventado 456');
    expect(row.phone, isNull);
    expect(row.discountEnabled, isTrue);
    expect(row.createdAt, tenAm.millisecondsSinceEpoch);
    expect(row.updatedAt, clock.current.millisecondsSinceEpoch);
  });

  test('BR-121: should leave nothing in the outbox: the data stays on this '
      'PC', () async {
    await dataSource.saveStore(buildStore(), isFirstRun: true);

    expect(await db.select(db.syncOutboxTable).get(), isEmpty);
  });

  test('BR-113: should refuse a first run once there is a user', () async {
    // Arrange
    await insertTestUser(db);

    // Act / Assert
    await expectLater(
      dataSource.saveStore(buildStore(), isFirstRun: true),
      refusedWith('BR-113'),
    );
    expect(await db.hasStore(), isFalse);
  });

  group('BR-11: the cutoff', () {
    test('should change until the first cash session, and not after, even '
        'closed', () async {
      // Arrange
      await dataSource.saveStore(buildStore(), isFirstRun: true);
      await insertTestUser(db);
      await dataSource.saveStore(
        buildStore(cutoffHour: 360),
        isFirstRun: false,
      );
      expect(await db.readCutoffMinutes(), 360);
      await openSalesSession(db);
      await db.customStatement(
        "UPDATE cash_sessions SET status = 'closed', closed_at = $morning, "
        'expected_amount = 5000, counted_amount = 5000, variance = 0, '
        "closed_by_user_id = 'user-admin'",
      );

      // Act / Assert
      expect((await dataSource.watchSettings().first).canChangeCutoff, isFalse);
      await expectLater(
        dataSource.saveStore(buildStore(cutoffHour: 420), isFirstRun: false),
        refusedWith('BR-11'),
      );
      expect(await db.readCutoffMinutes(), 360);

      // The rest can still be corrected.
      await dataSource.saveStore(
        buildStore(tradeName: 'Otro nombre', cutoffHour: 360),
        isFirstRun: false,
      );
      final row = await db.select(db.storeTable).getSingle();
      expect(row.tradeName, 'Otro nombre');
    });

    test('should be the default one for a store captured after the first '
        'session', () async {
      // Arrange — sold with no store: those sales are dated by the default.
      await insertTestUser(db);
      await openSalesSession(db);

      // Act / Assert
      await expectLater(
        dataSource.saveStore(buildStore(cutoffHour: 360), isFirstRun: false),
        refusedWith('BR-11'),
      );
      await dataSource.saveStore(buildStore(), isFirstRun: false);
      expect(await db.hasStore(), isTrue);
    });
  });
}
