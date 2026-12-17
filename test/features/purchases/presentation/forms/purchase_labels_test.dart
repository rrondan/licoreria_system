import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';
import 'package:licoreria_system/features/purchases/domain/entities/price_under_cost.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_document_type.dart';
import 'package:licoreria_system/features/purchases/domain/entities/recorded_purchase.dart';
import 'package:licoreria_system/features/purchases/presentation/forms/purchase_labels.dart';

import '../../../../support/purchases_fixtures.dart';

void main() {
  test('each document type has its name', () {
    expect(PurchaseDocumentType.values.map(PurchaseLabels.documentType), [
      PurchasesStrings.documentNone,
      PurchasesStrings.documentInvoice,
      PurchasesStrings.documentBoleta,
      PurchasesStrings.documentDeliveryNote,
    ]);
  });

  test('BR-127: a supplier is offered by name, with its RUC when it has '
      'one', () {
    expect(
      PurchaseLabels.supplierChoice(buildSupplier(ruc: '20000000001')),
      'Distribuidora Demo SAC · RUC 20000000001',
    );
    expect(
      PurchaseLabels.supplierChoice(buildSupplier(name: 'Proveedor Sin RUC')),
      'Proveedor Sin RUC',
    );
  });

  test('BR-03: a choice of the picker carries its factor', () {
    expect(
      PurchaseLabels.packagingChoice(
        buildPurchasablePackaging(name: 'Caja x24', factor: 24),
      ),
      'Caja x24 (24 u.)',
    );
  });

  test('BR-61: the cost now, and after once a line is valid', () {
    expect(
      PurchaseLabels.cost(before: 250, after: null),
      'Costo por unidad: S/ 2.50',
    );
    expect(
      PurchaseLabels.cost(before: 250, after: 288),
      'Costo por unidad: S/ 2.50 → S/ 2.88',
    );
  });

  test('BR-66: a price under the cost', () {
    expect(
      PurchaseLabels.underCost(
        const PriceUnderCost(packagingName: 'Botella', price: 450, cost: 460),
      ),
      'Botella: precio S/ 4.50, costo S/ 4.60. Se vende bajo el costo.',
    );
  });

  test('what a recorded purchase changed', () {
    const product = PurchasedProduct(
      productId: 'p',
      name: 'Cerveza Pilsen 650ml',
      stockBefore: -5,
      stockAfter: 1007,
      costBefore: 300,
      costAfter: 250,
      underCost: [],
    );
    expect(
      PurchaseLabels.recorded(
        const RecordedPurchase(
          purchaseId: 'x',
          total: 253000,
          products: [product],
          supplierName: null,
        ),
      ),
      'Compra registrada · S/ 2,530.00',
    );
    expect(
      PurchaseLabels.recordedProduct(product),
      'Cerveza Pilsen 650ml: -5 → 1,007 unidades · costo por unidad '
      'S/ 3.00 → S/ 2.50',
    );
  });
}
