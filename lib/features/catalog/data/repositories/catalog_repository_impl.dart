import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/repositories/base_repository.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/data/datasources/catalog_local_data_source.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product_with_packagings.dart';
import 'package:licoreria_system/features/catalog/domain/repositories/catalog_repository.dart';

/// The catalog repository — deliberately thin, and thin in a specific way.
///
/// It **re-propagates and never reclassifies** (ADR-0006 rule 4): `guard` turns a
/// thrown `AppError` into an `Error`, and knows nothing about `SqliteException`.
/// That is what keeps Phase 6 from touching this file — a second implementation, or
/// a decorator writing to the outbox, slots in beside it.
///
/// The one thing it adds is the deduplication of ADR-0033, and it is not optional:
/// **a repository that returns a raw `watch()` is incomplete.**
@LazySingleton(as: CatalogRepository)
class CatalogRepositoryImpl extends BaseRepository implements CatalogRepository {
  const CatalogRepositoryImpl(this._dataSource);

  final CatalogLocalDataSource _dataSource;

  @override
  Stream<List<ProductWithPackagings>> watchCatalog() =>
      distinctList(_dataSource.watchCatalog());

  @override
  Future<Result<ProductWithPackagings?, AppError>> findByBarcode(
    String barcode,
  ) => guard(() => _dataSource.findByBarcode(barcode));
}
