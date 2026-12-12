import 'package:licoreria_system/core/database/app_database.dart';

/// The `sync_outbox` payload of each sales row — ADR-0029.
///
/// Every column, by the same names the catalog's and the cash payloads use:
/// the row as it was written, so Phase 6 replays it without reading anything
/// else.
abstract final class SalesOutboxSerializer {
  static Map<String, Object?> sale(SalesTableData sale) => {
    'id': sale.id,
    'receiptNumber': sale.receiptNumber,
    'cashSessionId': sale.cashSessionId,
    'occurredAt': sale.occurredAt,
    'subtotal': sale.subtotal,
    'discount': sale.discount,
    'total': sale.total,
    'customerId': sale.customerId,
    'issuedDocument': sale.issuedDocument,
    'documentSeries': sale.documentSeries,
    'documentNumber': sale.documentNumber,
    'customerIdNumber': sale.customerIdNumber,
    'boletaRecordedAt': sale.boletaRecordedAt,
    'status': sale.status,
    'voidReason': sale.voidReason,
    'voidedAt': sale.voidedAt,
    'userId': sale.userId,
    'voidedByUserId': sale.voidedByUserId,
    'createdAt': sale.createdAt,
    'updatedAt': sale.updatedAt,
    'deletedAt': sale.deletedAt,
  };

  static Map<String, Object?> saleLine(SaleLinesTableData line) => {
    'id': line.id,
    'saleId': line.saleId,
    'productId': line.productId,
    'packagingId': line.packagingId,
    'productName': line.productName,
    'packagingName': line.packagingName,
    'factor': line.factor,
    'packagingQuantity': line.packagingQuantity,
    'baseQuantity': line.baseQuantity,
    'unitPrice': line.unitPrice,
    'isChilled': line.isChilled,
    'appliedChilledSurcharge': line.appliedChilledSurcharge,
    'subtotal': line.subtotal,
    'baseUnitCost': line.baseUnitCost,
    'isReturnableLine': line.isReturnableLine,
    'createdAt': line.createdAt,
    'updatedAt': line.updatedAt,
    'deletedAt': line.deletedAt,
  };

  static Map<String, Object?> salePayment(SalePaymentsTableData payment) => {
    'id': payment.id,
    'saleId': payment.saleId,
    'method': payment.method,
    'amount': payment.amount,
    'createdAt': payment.createdAt,
    'updatedAt': payment.updatedAt,
    'deletedAt': payment.deletedAt,
  };
}
