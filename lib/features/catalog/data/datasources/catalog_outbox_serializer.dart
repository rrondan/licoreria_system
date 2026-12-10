import 'package:licoreria_system/features/catalog/domain/entities/category.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_returnable.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product.dart';

/// Turns a catalog entity into the `sync_outbox.payload` map that
/// `OutboxWriter` encodes as JSON — ADR-0029.
///
/// Lives in `data/`, not `domain/`: an entity does not know synchronization
/// exists (ADR-0006). Phase 6 is the first real consumer of this payload's
/// shape, so it stays a plain field-by-field map rather than a format this
/// phase has any way to verify round-trips correctly.
abstract final class CatalogOutboxSerializer {
  static Map<String, Object?> product(Product product) => {
    'id': product.id,
    'name': product.name,
    'categoryId': product.categoryId,
    'currentStock': product.currentStock,
    'reorderLevel': product.reorderLevel,
    'averageCost': product.averageCost,
    'isReturnable': product.isReturnable,
    'isChillable': product.isChillable,
    'isActive': product.isActive,
    'pendingReview': product.pendingReview,
    'createdByUserId': product.createdByUserId,
    'createdAt': product.createdAt,
    'updatedAt': product.updatedAt,
    'deletedAt': product.deletedAt,
  };

  static Map<String, Object?> packaging(Packaging packaging) => {
    'id': packaging.id,
    'productId': packaging.productId,
    'name': packaging.name,
    'factor': packaging.factor,
    'barcode': packaging.barcode,
    'price': packaging.price,
    'chilledSurcharge': packaging.chilledSurcharge,
    'type': packaging.type.name,
    'isDefault': packaging.isDefault,
    'isActive': packaging.isActive,
    'createdAt': packaging.createdAt,
    'updatedAt': packaging.updatedAt,
    'deletedAt': packaging.deletedAt,
  };

  static Map<String, Object?> category(Category category) => {
    'id': category.id,
    'name': category.name,
    'sortOrder': category.sortOrder,
    'createdAt': category.createdAt,
    'updatedAt': category.updatedAt,
    'deletedAt': category.deletedAt,
  };

  static Map<String, Object?> returnableLink(PackagingReturnable link) => {
    'id': link.id,
    'packagingId': link.packagingId,
    'returnableProductId': link.returnableProductId,
    'quantity': link.quantity,
    'createdAt': link.createdAt,
    'updatedAt': link.updatedAt,
    'deletedAt': link.deletedAt,
  };
}
