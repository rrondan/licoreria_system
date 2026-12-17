import 'package:licoreria_system/core/database/product_outbox_payload.dart';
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
  /// The shape is core's, which the purchase writes too: one source, so the
  /// two can never drift apart.
  static Map<String, Object?> product(Product product) =>
      ProductOutboxPayload.of(product);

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
