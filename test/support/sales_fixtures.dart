import 'package:licoreria_system/core/boleta/boleta.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart.dart';
import 'package:licoreria_system/features/sales/domain/entities/packaging_deposit.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_line.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_status.dart';
import 'package:licoreria_system/features/sales/domain/entities/sellable_packaging.dart';

import 'cash_fixtures.dart';

/// The returnable bottle a Pilsen carries, at S/0.50 of deposit.
const PackagingDeposit bottleDeposit = PackagingDeposit(
  returnableProductId: 'prod-bottle',
  returnablePackagingId: 'pack-bottle',
  returnableName: 'Botella 650ml retornable',
  returnablePackagingName: 'Unidad',
  quantity: 1,
  deposit: 50,
  averageCost: 40,
);

/// The plastic crate, at S/10.00 of deposit.
const PackagingDeposit crateDeposit = PackagingDeposit(
  returnableProductId: 'prod-crate',
  returnablePackagingId: 'pack-crate-unit',
  returnableName: 'Jaba plástica x12',
  returnablePackagingName: 'Unidad',
  quantity: 1,
  deposit: 1000,
  averageCost: 800,
);

/// A Pilsen bottle: S/4.50, S/0.50 chilled, one returnable bottle.
SellablePackaging pilsenBottle({int currentStock = 96, int reorderLevel = 0}) =>
    SellablePackaging(
      productId: 'prod-pilsen',
      productName: 'Cerveza Pilsen 650ml retornable',
      packagingId: 'pack-pilsen-unit',
      packagingName: 'Botella',
      factor: 1,
      barcode: '7750182000123',
      price: 450,
      chilledSurcharge: 50,
      isChillable: true,
      isDefault: true,
      averageCost: 310,
      currentStock: currentStock,
      reorderLevel: reorderLevel,
      deposits: const [bottleDeposit],
    );

/// A crate of 12 Pilsen: S/45.00, S/3.00 chilled, 12 bottles and 1 crate.
SellablePackaging pilsenCrate({int currentStock = 96, int reorderLevel = 0}) =>
    SellablePackaging(
      productId: 'prod-pilsen',
      productName: 'Cerveza Pilsen 650ml retornable',
      packagingId: 'pack-pilsen-crate',
      packagingName: 'Jaba x12',
      factor: 12,
      barcode: null,
      price: 4500,
      chilledSurcharge: 300,
      isChillable: true,
      isDefault: false,
      averageCost: 310,
      currentStock: currentStock,
      reorderLevel: reorderLevel,
      deposits: [bottleDeposit.copyWith(quantity: 12), crateDeposit],
    );

/// A rum with no returnable and no chilling: S/32.00.
SellablePackaging rum({int currentStock = 12, int reorderLevel = 0}) =>
    SellablePackaging(
      productId: 'prod-rum',
      productName: 'Ron Cartavio 750ml',
      packagingId: 'pack-rum',
      packagingName: 'Botella',
      factor: 1,
      barcode: '7751234000011',
      price: 3200,
      chilledSurcharge: 0,
      isChillable: false,
      isDefault: true,
      averageCost: 2400,
      currentStock: currentStock,
      reorderLevel: reorderLevel,
      deposits: const [],
    );

Cart cartOf(List<(SellablePackaging, int)> items) {
  var cart = const Cart();
  for (final (packaging, quantity) in items) {
    cart = cart.add(packaging, quantity).$1;
  }
  return cart;
}

/// The rows behind [pilsenBottle], [pilsenCrate] and [rum], written with SQL so
/// the sales tests depend on no other feature's entities. Stock starts at what
/// the builders say, recorded as the cache only.
Future<void> seedSalesCatalog(AppDatabase db) async {
  await insertTestUser(db);
  for (final sql in const [
    'INSERT INTO categories (id, created_at, updated_at, name, sort_order) '
        "VALUES ('cat-1', 1, 1, 'Cerveza', 0)",
    'INSERT INTO products (id, created_at, updated_at, name, category_id, '
        'current_stock, average_cost, is_returnable, is_chillable) VALUES '
        "('prod-pilsen', 1, 1, 'Cerveza Pilsen 650ml retornable', 'cat-1', 96, "
        '310, 0, 1), '
        "('prod-rum', 1, 1, 'Ron Cartavio 750ml', 'cat-1', 12, 2400, 0, 0), "
        "('prod-bottle', 1, 1, 'Botella 650ml retornable', 'cat-1', 240, 40, "
        '1, 0), '
        "('prod-crate', 1, 1, 'Jaba plástica x12', 'cat-1', 20, 800, 1, 0), "
        "('prod-gone', 1, 1, 'Producto inactivo', 'cat-1', 0, 0, 0, 0)",
    "UPDATE products SET is_active = 0 WHERE id = 'prod-gone'",
    'INSERT INTO packagings (id, created_at, updated_at, product_id, name, '
        'factor, barcode, price, chilled_surcharge, type, is_default) VALUES '
        "('pack-pilsen-unit', 1, 1, 'prod-pilsen', 'Botella', 1, "
        "'7750182000123', 450, 50, 'both', 1), "
        "('pack-pilsen-crate', 2, 2, 'prod-pilsen', 'Jaba x12', 12, NULL, "
        "4500, 300, 'both', 0), "
        "('pack-pilsen-box', 3, 3, 'prod-pilsen', 'Caja x24', 24, NULL, "
        "NULL, NULL, 'purchase', 0), "
        "('pack-rum', 1, 1, 'prod-rum', 'Botella', 1, '7751234000011', 3200, "
        "NULL, 'both', 1), "
        "('pack-bottle', 1, 1, 'prod-bottle', 'Unidad', 1, NULL, 50, NULL, "
        "'both', 1), "
        "('pack-crate-unit', 1, 1, 'prod-crate', 'Unidad', 1, NULL, 1000, "
        "NULL, 'both', 1), "
        "('pack-gone', 1, 1, 'prod-gone', 'Unidad', 1, '7759999', 100, "
        "NULL, 'both', 1)",
    'INSERT INTO packaging_returnables (id, created_at, updated_at, '
        'packaging_id, returnable_product_id, quantity) VALUES '
        "('link-1', 1, 1, 'pack-pilsen-unit', 'prod-bottle', 1), "
        "('link-2', 2, 2, 'pack-pilsen-crate', 'prod-bottle', 12), "
        "('link-3', 3, 3, 'pack-pilsen-crate', 'prod-crate', 1)",
  ]) {
    await db.customStatement(sql);
  }
}

/// An open session, opened at [openedAt] (ten in the morning by default).
Future<void> openSalesSession(AppDatabase db, {int? openedAt}) =>
    db.customStatement(
      'INSERT INTO cash_sessions (id, created_at, updated_at, opened_at, '
      "opening_float, status, opened_by_user_id) VALUES ('session-1', 1, 1, "
      "${openedAt ?? morning}, 5000, 'open', 'user-admin')",
    );

/// A rum line as the sales list reads it back.
const SaleLine rumLine = SaleLine(
  productName: 'Ron Cartavio 750ml',
  packagingName: 'Botella',
  packagingQuantity: 1,
  unitPrice: 3200,
  appliedChilledSurcharge: 0,
  subtotal: 3200,
  isReturnableLine: false,
);

/// A recorded sale of the open session, paid in cash by default, sold by
/// Rosa, the administrator.
Sale buildSale({
  String id = 'sale-1',
  int receiptNumber = 1,
  int total = 3200,
  String userId = 'user-admin',
  String userName = 'Rosa',
  List<SalePayment>? payments,
  List<SaleLine> lines = const [rumLine],
  SaleStatus status = SaleStatus.completed,
  String? voidReason,
  String? voidedByName,
  Boleta? boleta,
  String? customerName,
}) => Sale(
  id: id,
  receiptNumber: receiptNumber,
  occurredAt: morning,
  total: total,
  status: status,
  userId: userId,
  userName: userName,
  lines: lines,
  payments:
      payments ?? [SalePayment(method: PaymentMethod.cash, amount: total)],
  voidReason: voidReason,
  voidedAt: status == SaleStatus.voided ? morning : null,
  voidedByName: voidedByName,
  boleta: boleta,
  customerName: customerName,
);
