/// Test data builders for the catalog — ADR-0017, rule 5.
///
/// The reference project had **one** shared builder, used exactly once, against 45
/// files declaring their own mocks. Builders live here so a new test costs a line
/// rather than thirty, because how much a test costs to start decides whether it
/// gets written.
library;

import 'package:licoreria_system/features/catalog/domain/entities/category.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_returnable.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_type.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product_with_packagings.dart';

/// A product with sensible defaults, overridable one field at a time.
Product buildProduct({
  String id = 'prod-1',
  String name = 'Cerveza Pilsen 650ml retornable',
  String categoryId = 'cat-1',
  int currentStock = 48,
  int reorderLevel = 12,
  int averageCost = 310,
  bool isReturnable = false,
  bool isChillable = true,
  bool isActive = true,
  bool pendingReview = false,
  String? createdByUserId,
  int createdAt = 1,
  int updatedAt = 1,
  int? deletedAt,
}) => Product(
  id: id,
  name: name,
  categoryId: categoryId,
  currentStock: currentStock,
  reorderLevel: reorderLevel,
  averageCost: averageCost,
  isReturnable: isReturnable,
  isChillable: isChillable,
  isActive: isActive,
  pendingReview: pendingReview,
  createdByUserId: createdByUserId,
  createdAt: createdAt,
  updatedAt: updatedAt,
  deletedAt: deletedAt,
);

/// A packaging. Prices are céntimos — `400` is S/ 4.00.
Packaging buildPackaging({
  String id = 'pack-1',
  String productId = 'prod-1',
  String name = 'Unidad',
  int factor = 1,
  String? barcode = '7750182001019',
  int? price = 400,
  int? chilledSurcharge = 100,
  PackagingType type = PackagingType.both,
  bool isDefault = true,
  bool isActive = true,
  int createdAt = 1,
  int updatedAt = 1,
  int? deletedAt,
}) => Packaging(
  id: id,
  productId: productId,
  name: name,
  factor: factor,
  barcode: barcode,
  price: price,
  chilledSurcharge: chilledSurcharge,
  type: type,
  isDefault: isDefault,
  isActive: isActive,
  createdAt: createdAt,
  updatedAt: updatedAt,
  deletedAt: deletedAt,
);

/// The aggregate the catalog screen consumes.
ProductWithPackagings buildEntry({
  Product? product,
  List<Packaging>? packagings,
}) => ProductWithPackagings(
  product: product ?? buildProduct(),
  packagings: packagings ?? [buildPackaging()],
);

Category buildCategory({
  String id = 'cat-1',
  String name = 'Cerveza',
  int sortOrder = 0,
  int createdAt = 1,
  int updatedAt = 1,
  int? deletedAt,
}) => Category(
  id: id,
  name: name,
  sortOrder: sortOrder,
  createdAt: createdAt,
  updatedAt: updatedAt,
  deletedAt: deletedAt,
);

/// One returnable a packaging implies — BR-31.
PackagingReturnable buildReturnableLink({
  String id = 'pr-1',
  String packagingId = 'pack-1',
  String returnableProductId = 'prod-returnable',
  int quantity = 1,
  int createdAt = 1,
  int updatedAt = 1,
  int? deletedAt,
}) => PackagingReturnable(
  id: id,
  packagingId: packagingId,
  returnableProductId: returnableProductId,
  quantity: quantity,
  createdAt: createdAt,
  updatedAt: updatedAt,
  deletedAt: deletedAt,
);
