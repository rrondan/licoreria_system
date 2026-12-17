import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/features/purchases/domain/entities/supplier.dart';

/// The `sync_outbox` payload of each purchases row — ADR-0029.
///
/// Every column, by the same names the other features' payloads use: the row
/// as it was written, so Phase 6 replays it without reading anything else. A
/// product's payload is core's `ProductOutboxPayload`, the one the catalog
/// writes too.
abstract final class PurchasesOutboxSerializer {
  static Map<String, Object?> purchase(PurchasesTableData purchase) => {
    'id': purchase.id,
    'supplierId': purchase.supplierId,
    'occurredAt': purchase.occurredAt,
    'documentType': purchase.documentType,
    'documentNumber': purchase.documentNumber,
    'total': purchase.total,
    'notes': purchase.notes,
    'userId': purchase.userId,
    'authorizedByUserId': purchase.authorizedByUserId,
    'createdAt': purchase.createdAt,
    'updatedAt': purchase.updatedAt,
    'deletedAt': purchase.deletedAt,
  };

  static Map<String, Object?> line(PurchaseLinesTableData line) => {
    'id': line.id,
    'purchaseId': line.purchaseId,
    'productId': line.productId,
    'packagingId': line.packagingId,
    'packagingQuantity': line.packagingQuantity,
    'appliedFactor': line.appliedFactor,
    'baseQuantity': line.baseQuantity,
    'baseUnitCost': line.baseUnitCost,
    'subtotal': line.subtotal,
    'createdAt': line.createdAt,
    'updatedAt': line.updatedAt,
    'deletedAt': line.deletedAt,
  };

  /// BR-127: the seven columns a supplier syncs with.
  static Map<String, Object?> supplier(Supplier supplier) => {
    'id': supplier.id,
    'name': supplier.name,
    'ruc': supplier.ruc,
    'phone': supplier.phone,
    'notes': supplier.notes,
    'createdAt': supplier.createdAt,
    'updatedAt': supplier.updatedAt,
  };
}
