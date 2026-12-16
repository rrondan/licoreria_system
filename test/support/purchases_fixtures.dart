/// Test data builders for the purchase — ADR-0017, rule 5.
library;

import 'package:licoreria_system/features/purchases/domain/entities/purchasable_packaging.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchasable_product.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_line_draft.dart';

/// A packaging as the purchase sees it. Prices are céntimos.
PurchasablePackaging buildPurchasablePackaging({
  String id = 'pack-unit',
  String name = 'Unidad',
  int factor = 1,
  String? barcode = '7750182001019',
  bool isPurchaseType = true,
  bool isActive = true,
  int? price = 400,
}) => PurchasablePackaging(
  id: id,
  name: name,
  factor: factor,
  barcode: barcode,
  isPurchaseType: isPurchaseType,
  isActive: isActive,
  price: price,
);

/// A product with its packagings: by default the unit, which is bought and
/// sold, and a crate of 12 bought only.
PurchasableProduct buildPurchasableProduct({
  String id = 'prod-1',
  String name = 'Cerveza Pilsen 650ml',
  bool isActive = true,
  int currentStock = 0,
  int averageCost = 0,
  List<PurchasablePackaging>? packagings,
}) => PurchasableProduct(
  id: id,
  name: name,
  isActive: isActive,
  currentStock: currentStock,
  averageCost: averageCost,
  packagings:
      packagings ??
      [
        buildPurchasablePackaging(),
        buildPurchasablePackaging(
          id: 'pack-crate',
          name: 'Jaba x12',
          factor: 12,
          barcode: null,
          price: null,
        ),
      ],
);

/// A line of the purchase being written. By default a valid one: the crate
/// of [product], 2 packs at S/ 30.00.
PurchaseLineDraft buildLineDraft({
  PurchasableProduct? product,
  String? packagingId = 'pack-crate',
  int? packs = 2,
  int? costPerPack = 3000,
}) {
  final owner = product ?? buildPurchasableProduct();
  return PurchaseLineDraft(
    product: owner,
    packaging: packagingId == null
        ? null
        : owner.packagings.singleWhere((p) => p.id == packagingId),
    packs: packs,
    costPerPack: costPerPack,
  );
}
