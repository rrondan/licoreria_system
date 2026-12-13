import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/repositories/base_repository.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/store/data/datasources/store_local_data_source.dart';
import 'package:licoreria_system/features/store/domain/entities/store.dart';
import 'package:licoreria_system/features/store/domain/entities/store_settings.dart';
import 'package:licoreria_system/features/store/domain/repositories/store_repository.dart';

@LazySingleton(as: StoreRepository)
class StoreRepositoryImpl extends BaseRepository implements StoreRepository {
  const StoreRepositoryImpl(this._dataSource);

  final StoreLocalDataSource _dataSource;

  /// One value, not a list, so `distinct` compares it whole (ADR-0033).
  @override
  Stream<StoreSettings> watchSettings() =>
      _dataSource.watchSettings().distinct();

  @override
  Future<Result<void, AppError>> saveStore(
    Store store, {
    required bool isFirstRun,
  }) => guard(() => _dataSource.saveStore(store, isFirstRun: isFirstRun));
}
