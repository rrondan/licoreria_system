import 'package:licoreria_system/features/catalog/domain/entities/product.dart';

/// The `sync_outbox.payload` of a `products` row — ADR-0029.
///
/// **The one source of that payload's shape.** Two features write a product:
/// the catalog, which edits it, and the purchase, which writes its average cost
/// (BR-61). A feature cannot import another, and a product row of another shape
/// would break Phase 6's sync, so both build the map here.
///
/// It reads the drift row of `products`, which is the catalog's `Product`
/// through `@UseRowClass` (ADR-0023), the way `AppDatabase` reads it. A caller
/// gets one from `database.productsTable` without naming the catalog.
abstract final class ProductOutboxPayload {
  static Map<String, Object?> of(Product row) => {
    'id': row.id,
    'name': row.name,
    'categoryId': row.categoryId,
    'currentStock': row.currentStock,
    'reorderLevel': row.reorderLevel,
    'averageCost': row.averageCost,
    'isReturnable': row.isReturnable,
    'isChillable': row.isChillable,
    'isActive': row.isActive,
    'pendingReview': row.pendingReview,
    'createdByUserId': row.createdByUserId,
    'createdAt': row.createdAt,
    'updatedAt': row.updatedAt,
    'deletedAt': row.deletedAt,
  };
}
