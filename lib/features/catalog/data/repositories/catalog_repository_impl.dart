import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/repositories/base_repository.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/data/datasources/catalog_local_data_source.dart';
import 'package:licoreria_system/features/catalog/domain/entities/category.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_returnable.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product_with_packagings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/stock_exit_type.dart';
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
class CatalogRepositoryImpl extends BaseRepository
    implements CatalogRepository {
  const CatalogRepositoryImpl(this._dataSource);

  final CatalogLocalDataSource _dataSource;

  @override
  Stream<List<ProductWithPackagings>> watchCatalog() =>
      distinctList(_dataSource.watchCatalog());

  @override
  Future<Result<ProductWithPackagings?, AppError>> findByBarcode(
    String barcode,
  ) => guard(() => _dataSource.findByBarcode(barcode));

  @override
  Future<Result<Map<String, List<PackagingReturnable>>, AppError>>
  findReturnableLinks(String productId) =>
      guard(() => _dataSource.findReturnableLinks(productId));

  @override
  Future<Result<List<ProductWithPackagings>, AppError>> findPackagingsLinkingTo(
    String returnableProductId,
  ) => guard(() => _dataSource.findPackagingsLinkingTo(returnableProductId));

  @override
  Future<Result<ProductWithPackagings, AppError>> saveProduct({
    required Product product,
    required bool isNew,
    required List<Packaging> packagings,
    required Map<String, List<PackagingReturnable>>
    returnableLinksByPackagingId,
  }) => guard(
    () => _dataSource.saveProduct(
      product: product,
      isNew: isNew,
      packagings: packagings,
      returnableLinksByPackagingId: returnableLinksByPackagingId,
    ),
  );

  @override
  Future<Result<int, AppError>> recordStocktake(
    String productId,
    int countedUnits,
  ) => guard(() => _dataSource.recordStocktake(productId, countedUnits));

  @override
  Future<Result<int, AppError>> recordStockExit({
    required String productId,
    required StockExitType type,
    required int units,
    required String reason,
    required int? amount,
    required String userId,
  }) => guard(
    () => _dataSource.recordStockExit(
      productId: productId,
      type: type,
      units: units,
      reason: reason,
      amount: amount,
      userId: userId,
    ),
  );

  @override
  Future<Result<void, AppError>> setProductActive(
    String productId, {
    required bool isActive,
  }) =>
      guard(() => _dataSource.setProductActive(productId, isActive: isActive));

  @override
  Future<Result<void, AppError>> setPackagingActive(
    String packagingId, {
    required bool isActive,
  }) => guard(
    () => _dataSource.setPackagingActive(packagingId, isActive: isActive),
  );

  @override
  Stream<List<Category>> watchCategories() =>
      distinctList(_dataSource.watchCategories());

  @override
  Future<Result<Category, AppError>> createCategory(Category category) =>
      guard(() => _dataSource.createCategory(category));

  @override
  Future<Result<void, AppError>> renameCategory(String id, String name) =>
      guard(() => _dataSource.renameCategory(id, name));

  @override
  Future<Result<void, AppError>> reorderCategories(List<String> orderedIds) =>
      guard(() => _dataSource.reorderCategories(orderedIds));
}
