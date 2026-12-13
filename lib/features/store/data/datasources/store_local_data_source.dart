import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/store_cutoff.dart';
import 'package:licoreria_system/core/datasources/base_local_data_source.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/clock.dart';
import 'package:licoreria_system/features/store/constants/store_strings.dart';
import 'package:licoreria_system/features/store/domain/entities/nrus_category.dart';
import 'package:licoreria_system/features/store/domain/entities/store.dart';
import 'package:licoreria_system/features/store/domain/entities/store_settings.dart';

/// Reads and writes the one row of `store` — BR-121.
///
/// **It writes no outbox row**, on purpose: the store's data does not leave the
/// PC, and whether it ever does is Phase 6's decision (BR-121).
@lazySingleton
class StoreLocalDataSource extends BaseLocalDataSource {
  const StoreLocalDataSource(super.database, this._clock);

  final Clock _clock;

  Stream<StoreSettings> watchSettings() => database
      .watchTables({
        database.storeTable,
        database.cashSessionsTable,
        database.parametersTable,
      })
      .asyncMap(
        (_) => database.transaction(() async {
          final row = await _row();
          return StoreSettings(
            store: row == null ? null : _storeOf(row),
            cutoffHour: await database.readCutoffMinutes(),
            canChangeCutoff: !await _hasCashSessions(),
            category1Limit: await _parameter('monthly_threshold_cat1'),
            category2Limit: await _parameter('monthly_threshold_cat2'),
          );
        }),
      );

  Future<void> saveStore(Store store, {required bool isFirstRun}) =>
      transaction(() async {
        if (isFirstRun && await database.usersTable.count().getSingle() > 0) {
          throw const AppError.business(
            message: AppStrings.needsAdministrator,
            code: 'BR-113',
            context: 'saveStore',
          );
        }
        if (store.cutoffHour != await database.readCutoffMinutes() &&
            await _hasCashSessions()) {
          throw const AppError.business(
            message: StoreStrings.cutoffLocked,
            code: 'BR-11',
            context: 'saveStore',
          );
        }
        final now = _clock.now().millisecondsSinceEpoch;
        final row = StoreTableCompanion(
          tradeName: Value(store.tradeName),
          ruc: Value(store.ruc),
          address: Value(store.address),
          phone: Value(store.phone),
          nrusCategory: Value(store.nrusCategory.code),
          cutoffHour: Value(store.cutoffHour),
          receiptFooter: Value(store.receiptFooter),
          updatedAt: Value(now),
        );
        if (await _row() == null) {
          await database
              .into(database.storeTable)
              .insert(
                row.copyWith(id: const Value(_id), createdAt: Value(now)),
              );
        } else {
          await database.update(database.storeTable).write(row);
        }
      }, context: 'saveStore');

  /// The key of the single row (its `CHECK` allows no other).
  static const String _id = 'store';

  Future<StoreTableData?> _row() =>
      database.select(database.storeTable).getSingleOrNull();

  /// BR-11: a session, open, closed or deleted, has sales dated by the cutoff.
  Future<bool> _hasCashSessions() async =>
      await database.cashSessionsTable.count().getSingle() > 0;

  /// Seeded with the schema; a missing one is a broken database, not a zero.
  Future<int> _parameter(String key) async {
    final row = await (database.select(
      database.parametersTable,
    )..where((p) => p.key.equals(key) & p.deletedAt.isNull())).getSingle();
    return row.value;
  }

  static Store _storeOf(StoreTableData row) => Store(
    tradeName: row.tradeName,
    ruc: row.ruc,
    address: row.address,
    phone: row.phone,
    nrusCategory: NrusCategory.fromCode(row.nrusCategory),
    cutoffHour: row.cutoffHour,
    receiptFooter: row.receiptFooter,
  );
}
