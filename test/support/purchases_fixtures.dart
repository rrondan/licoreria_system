/// Test data builders for the purchase — ADR-0017, rule 5.
library;

import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchasable_packaging.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchasable_product.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_line_draft.dart';
import 'package:licoreria_system/features/purchases/domain/entities/supplier.dart';

import 'cash_fixtures.dart';

/// A packaging as the purchase sees it. Prices are céntimos. [returnables]
/// maps a returnable product's id to how many one pack carries (BR-31).
PurchasablePackaging buildPurchasablePackaging({
  String id = 'pack-unit',
  String name = 'Unidad',
  int factor = 1,
  String? barcode = '7750182001019',
  bool isPurchaseType = true,
  bool isActive = true,
  int? price = 400,
  Map<String, int> returnables = const {},
}) => PurchasablePackaging(
  id: id,
  name: name,
  factor: factor,
  barcode: barcode,
  isPurchaseType: isPurchaseType,
  isActive: isActive,
  price: price,
  returnables: returnables,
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

/// A catalog in a real database, as the purchase reads it. Every product
/// starts with no stock and no cost, as the store's do before their first
/// purchase: stock is only ever built through movements (INV-18).
///
/// - `prod-pilsen` is bought by the bottle (both), the crate of 12 (both,
///   carrying 12 bottles and a crate), the box of 24 (purchase only) and sold
///   by the six-pack (sale only).
/// - `prod-rum` is bought and sold by the bottle.
/// - `prod-bottle` and `prod-crate` are the returnables of the crate.
/// - `prod-gone` is inactive and `prod-deleted` deleted.
Future<void> seedPurchasesCatalog(AppDatabase db) async {
  await insertTestUser(db);
  await insertTestUser(
    db,
    id: 'user-assistant',
    name: 'Luis',
    role: 'assistant',
  );
  for (final sql in const [
    'INSERT INTO categories (id, created_at, updated_at, name, sort_order) '
        "VALUES ('cat-1', 1, 1, 'Cerveza', 0)",
    'INSERT INTO products (id, created_at, updated_at, name, category_id, '
        'is_returnable, is_chillable) VALUES '
        "('prod-pilsen', 1, 1, 'Cerveza Pilsen 650ml retornable', 'cat-1', 0, "
        '1), '
        "('prod-rum', 1, 1, 'Ron Cartavio 750ml', 'cat-1', 0, 0), "
        "('prod-bottle', 1, 1, 'Botella 650ml retornable', 'cat-1', 1, 0), "
        "('prod-crate', 1, 1, 'Jaba plástica x12', 'cat-1', 1, 0), "
        "('prod-gone', 1, 1, 'Producto inactivo', 'cat-1', 0, 0), "
        "('prod-deleted', 1, 1, 'Producto borrado', 'cat-1', 0, 0)",
    "UPDATE products SET is_active = 0 WHERE id = 'prod-gone'",
    "UPDATE products SET deleted_at = 5 WHERE id = 'prod-deleted'",
    'INSERT INTO packagings (id, created_at, updated_at, product_id, name, '
        'factor, barcode, price, chilled_surcharge, type, is_default) VALUES '
        "('pack-pilsen-unit', 1, 1, 'prod-pilsen', 'Botella', 1, "
        "'7750182000123', 450, 50, 'both', 1), "
        "('pack-pilsen-six', 2, 2, 'prod-pilsen', 'Six-pack', 6, NULL, 2600, "
        "NULL, 'sale', 0), "
        "('pack-pilsen-crate', 3, 3, 'prod-pilsen', 'Jaba x12', 12, NULL, "
        "4500, 300, 'both', 0), "
        "('pack-pilsen-box', 4, 4, 'prod-pilsen', 'Caja x24', 24, NULL, NULL, "
        "NULL, 'purchase', 0), "
        "('pack-rum', 1, 1, 'prod-rum', 'Botella', 1, '7751234000011', 3200, "
        "NULL, 'both', 1), "
        "('pack-bottle', 1, 1, 'prod-bottle', 'Unidad', 1, NULL, 50, NULL, "
        "'sale', 1), "
        "('pack-crate-unit', 1, 1, 'prod-crate', 'Unidad', 1, NULL, 1000, "
        "NULL, 'sale', 1), "
        "('pack-gone', 1, 1, 'prod-gone', 'Unidad', 1, '7759999000011', 100, "
        "NULL, 'both', 1), "
        "('pack-deleted', 1, 1, 'prod-deleted', 'Unidad', 1, "
        "'7758888000011', 100, NULL, 'both', 1)",
    'INSERT INTO packaging_returnables (id, created_at, updated_at, '
        'packaging_id, returnable_product_id, quantity) VALUES '
        "('link-1', 1, 1, 'pack-pilsen-crate', 'prod-bottle', 12), "
        "('link-2', 2, 2, 'pack-pilsen-crate', 'prod-crate', 1)",
  ]) {
    await db.customStatement(sql);
  }
}

/// A supplier as the table holds it. By default the demo's distributor, with
/// no RUC, phone or note.
Supplier buildSupplier({
  String id = 'supplier-1',
  String name = 'Distribuidora Demo SAC',
  String? ruc,
  String? phone,
  String? notes,
}) => Supplier(
  id: id,
  name: name,
  ruc: ruc,
  phone: phone,
  notes: notes,
  createdAt: 1,
  updatedAt: 1,
  deletedAt: null,
);
