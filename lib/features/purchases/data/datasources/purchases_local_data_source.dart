import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/user_role.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/database/product_outbox_payload.dart';
import 'package:licoreria_system/core/datasources/base_local_data_source.dart';
import 'package:licoreria_system/core/datasources/inventory_local_data_source.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/clock.dart';
import 'package:licoreria_system/core/utils/id_generator.dart';
import 'package:licoreria_system/core/utils/search_text.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';
import 'package:licoreria_system/features/purchases/data/datasources/purchases_outbox_serializer.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchasable_packaging.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchasable_product.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_document_type.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_line.dart';
import 'package:licoreria_system/features/purchases/domain/entities/recorded_purchase.dart';
import 'package:licoreria_system/features/purchases/domain/usecases/purchase_cost_rules.dart';

/// Reads what can be bought and records a purchase — F5; BR-60, BR-61.
///
/// **It reads the catalog tables with its own queries.** The rows of
/// `products` and `packagings` are the catalog's entities (ADR-0023), and a
/// feature does not import another (CLAUDE.md, Architecture), so this reads
/// them through `database` and builds the purchase's own entities. A
/// product's outbox payload is core's [ProductOutboxPayload], the one the
/// catalog writes.
///
/// **One transaction per purchase (ADR-0024)**: the purchase, its lines, one
/// movement per line through [InventoryLocalDataSource] — the one writer of
/// movements, which joins this transaction and keeps the stock cache —, each
/// product's average cost, and every outbox row, together or not at all. It
/// needs no cash session and moves no cash: paying the supplier from the
/// drawer is a withdrawal of BR-73.
@lazySingleton
class PurchasesLocalDataSource extends BaseLocalDataSource {
  const PurchasesLocalDataSource(
    super.database,
    this._clock,
    this._outbox,
    this._inventory,
  );

  final Clock _clock;
  final OutboxWriter _outbox;
  final InventoryLocalDataSource _inventory;

  static const String _purchase = 'purchase';
  static const String _saleOnly = 'sale';

  /// Re-read on any write to the three tables — a link added, removed or
  /// changed included; the repository deduplicates what comes out
  /// (ADR-0033).
  Stream<List<PurchasableProduct>> watchPurchasableProducts() => database
      .watchTables({
        database.productsTable,
        database.packagingsTable,
        database.packagingReturnablesTable,
      })
      .asyncMap((_) => database.transaction(_readProducts));

  /// Every product not deleted, by name, each with its packagings not deleted,
  /// by factor, and the returnables each one carries.
  Future<List<PurchasableProduct>> _readProducts() async {
    final products = await (database.select(
      database.productsTable,
    )..where((p) => p.deletedAt.isNull())).get();
    final packagings =
        await (database.select(database.packagingsTable)
              ..where((k) => k.deletedAt.isNull())
              ..orderBy([
                (k) => OrderingTerm(expression: k.factor),
                (k) => OrderingTerm(expression: k.id),
              ]))
            .get();
    final returnables = await _readReturnables();
    final byProduct = <String, List<PurchasablePackaging>>{};
    for (final packaging in packagings) {
      byProduct
          .putIfAbsent(packaging.productId, () => [])
          .add(
            PurchasablePackaging(
              id: packaging.id,
              name: packaging.name,
              factor: packaging.factor,
              barcode: packaging.barcode,
              isPurchaseType: packaging.type.name != _saleOnly,
              isActive: packaging.isActive,
              price: packaging.price,
              returnables: returnables[packaging.id] ?? const {},
            ),
          );
    }
    return SearchText.alphabetical([
      for (final product in products)
        PurchasableProduct(
          id: product.id,
          name: product.name,
          isActive: product.isActive,
          currentStock: product.currentStock,
          averageCost: product.averageCost,
          packagings: byProduct[product.id] ?? const [],
        ),
    ], textOf: (product) => product.name);
  }

  /// The returnables each packaging carries, keyed by packaging id: the
  /// returnable product's id → how many one pack carries, in link order
  /// (BR-31).
  ///
  /// Not the sale's reading: the purchase charges no deposit, so it keeps an
  /// inactive returnable — its empties leave the store all the same (BR-32) —
  /// and needs no packaging of factor 1 of it. Both drop a deleted link and a
  /// link to a deleted product (INV-08).
  Future<Map<String, Map<String, int>>> _readReturnables() async {
    final rows = await database.customSelect('''
      SELECT l.packaging_id, l.returnable_product_id, l.quantity
      FROM packaging_returnables l
      JOIN products r ON r.id = l.returnable_product_id
                     AND r.deleted_at IS NULL
      WHERE l.deleted_at IS NULL
      ORDER BY l.created_at, l.id
    ''').get();
    final returnables = <String, Map<String, int>>{};
    for (final row in rows) {
      final packagingId = row.read<String>('packaging_id');
      final returnableId = row.read<String>('returnable_product_id');
      (returnables[packagingId] ??= {})[returnableId] = row.read<int>(
        'quantity',
      );
    }
    return returnables;
  }

  /// Records the purchase — F5 step 4. See the class comment.
  ///
  /// Each product's stock and cost are read **once, before the first
  /// movement** (BR-61): a movement adds to the stock, so a product with two
  /// lines read after the first would be averaged over the wrong stock. The
  /// supplier chosen is read inside it too, before anything is written
  /// (BR-127).
  Future<RecordedPurchase> recordPurchase({
    required List<PurchaseLine> lines,
    required PurchaseDocumentType documentType,
    required String? documentNumber,
    required String userId,
    required String? authorizedByUserId,
    required String? supplierId,
  }) => transaction(() async {
    await _requireMayRecord(userId, authorizedByUserId);
    final supplierName = supplierId == null
        ? null
        : await _requireSupplier(supplierId);

    // Every line checked, and every figure read, before anything is written.
    final before = <String, ({int stock, int cost})>{};
    for (final line in lines) {
      final product = await _requireBuyable(line);
      before.putIfAbsent(
        product.id,
        () => (stock: product.currentStock, cost: product.averageCost),
      );
    }

    final now = _now();
    final total = lines.fold(
      0,
      (sum, line) =>
          sum +
          PurchaseCostRules.subtotal(
            packs: line.packs,
            costPerPack: line.costPerPack,
          ),
    );
    final purchase = await database
        .into(database.purchasesTable)
        .insertReturning(
          PurchasesTableCompanion.insert(
            id: Value(IdGenerator.newId()),
            supplierId: Value(supplierId),
            occurredAt: now,
            documentType: Value(documentType.stored),
            documentNumber: Value(documentNumber),
            total: total,
            userId: userId,
            authorizedByUserId: Value(authorizedByUserId),
            createdAt: now,
            updatedAt: now,
          ),
        );
    await _outbox.write(
      entity: 'purchases',
      entityId: purchase.id,
      operation: 'insert',
      payload: PurchasesOutboxSerializer.purchase(purchase),
    );

    final bought = <String, ({int subtotal, int baseQuantity})>{};
    for (final line in lines) {
      // The factor was compared with the packaging's inside this transaction,
      // so the line's is the packaging's: the snapshot (BR-06).
      final baseQuantity = line.packs * line.factor;
      final subtotal = PurchaseCostRules.subtotal(
        packs: line.packs,
        costPerPack: line.costPerPack,
      );
      final baseUnitCost = PurchaseCostRules.baseUnitCost(
        costPerPack: line.costPerPack,
        factor: line.factor,
      );
      final row = await database
          .into(database.purchaseLinesTable)
          .insertReturning(
            PurchaseLinesTableCompanion.insert(
              id: Value(IdGenerator.newId()),
              purchaseId: purchase.id,
              productId: line.productId,
              packagingId: line.packagingId,
              packagingQuantity: line.packs,
              appliedFactor: line.factor,
              baseQuantity: baseQuantity,
              baseUnitCost: baseUnitCost,
              subtotal: subtotal,
              createdAt: now,
              updatedAt: now,
            ),
          );
      await _outbox.write(
        entity: 'purchase_lines',
        entityId: row.id,
        operation: 'insert',
        payload: PurchasesOutboxSerializer.line(row),
      );
      await _inventory.recordMovement(
        productId: line.productId,
        type: _purchase,
        baseQuantity: baseQuantity,
        occurredAt: now,
        packagingId: line.packagingId,
        packagingQuantity: line.packs,
        baseUnitCost: baseUnitCost,
        referenceType: _purchase,
        referenceId: purchase.id,
      );
      final sums = bought[line.productId];
      bought[line.productId] = (
        subtotal: (sums?.subtotal ?? 0) + subtotal,
        baseQuantity: (sums?.baseQuantity ?? 0) + baseQuantity,
      );
    }

    // BR-61: once per product, from the figures read before.
    for (final MapEntry(key: productId, value: sums) in bought.entries) {
      final figures = before[productId]!;
      await database.customUpdate(
        'UPDATE products SET average_cost = ?, updated_at = ? WHERE id = ?',
        variables: [
          Variable<int>(
            PurchaseCostRules.averageAfter(
              stock: figures.stock,
              averageCost: figures.cost,
              subtotal: sums.subtotal,
              baseQuantity: sums.baseQuantity,
            ),
          ),
          Variable<int>(now),
          Variable<String>(productId),
        ],
        updates: {database.productsTable},
      );
      final written = await (database.select(
        database.productsTable,
      )..where((p) => p.id.equals(productId))).getSingle();
      await _outbox.write(
        entity: 'products',
        entityId: productId,
        operation: 'update',
        payload: ProductOutboxPayload.of(written),
      );
    }

    // What changed, read from what was written (F5, BR-66).
    final after = {
      for (final product in await _readProducts()) product.id: product,
    };
    return RecordedPurchase(
      purchaseId: purchase.id,
      total: total,
      products: [
        for (final MapEntry(key: productId, value: figures) in before.entries)
          PurchasedProduct(
            productId: productId,
            name: after[productId]!.name,
            stockBefore: figures.stock,
            stockAfter: after[productId]!.currentStock,
            costBefore: figures.cost,
            costAfter: after[productId]!.averageCost,
            underCost: PurchaseCostRules.underCost(
              after[productId]!,
              after[productId]!.averageCost,
            ),
          ),
      ],
      supplierName: supplierName,
      handedReturnables: const [],
    );
  }, context: 'recordPurchase');

  /// BR-127: the supplier chosen, as it is now. Refused when it was deleted
  /// meanwhile — by a later sync, say — or is not in the table at all.
  /// Returns its name, as the summary shows it.
  Future<String> _requireSupplier(String supplierId) async {
    final supplier =
        await (database.select(database.suppliersTable)
              ..where((s) => s.id.equals(supplierId) & s.deletedAt.isNull()))
            .getSingleOrNull();
    if (supplier != null) return supplier.name;
    throw const AppError.business(
      message: PurchasesStrings.supplierGone,
      code: 'BR-127',
      context: 'recordPurchase',
    );
  }

  /// BR-115, behind the use case: the administrator records on her own; an
  /// assistant only with the authorization of an administrator who is still
  /// active now.
  Future<void> _requireMayRecord(
    String userId,
    String? authorizedByUserId,
  ) async {
    final mayRecord = authorizedByUserId == null
        ? await _isAdministrator(userId, mustBeActive: false)
        : await _isAdministrator(authorizedByUserId, mustBeActive: true);
    if (!mayRecord) {
      throw const AppError.business(
        message: PurchasesStrings.needsAdministrator,
        code: 'BR-115',
        context: 'recordPurchase',
      );
    }
  }

  Future<bool> _isAdministrator(
    String userId, {
    required bool mustBeActive,
  }) async {
    final user =
        await (database.select(database.usersTable)
              ..where((u) => u.id.equals(userId) & u.deletedAt.isNull()))
            .getSingleOrNull();
    return user != null &&
        user.role == UserRole.admin.name &&
        (user.isActive || !mustBeActive);
  }

  /// BR-06: the packaging of [line] as it is now. Refused when it can no
  /// longer be bought — deleted, inactive, sale only, another product's, or
  /// its product inactive or deleted — or when its factor is not the one the
  /// line was written with. Returns the line's product as it is now.
  Future<({String id, int currentStock, int averageCost})> _requireBuyable(
    PurchaseLine line,
  ) async {
    final product = await (database.select(
      database.productsTable,
    )..where((p) => p.id.equals(line.productId))).getSingleOrNull();
    final packaging = await (database.select(
      database.packagingsTable,
    )..where((k) => k.id.equals(line.packagingId))).getSingleOrNull();
    if (product == null || packaging == null) {
      throw AppErrorFactories.persistenceMissingReference(
        code: 'purchase_lines',
        context: 'recordPurchase',
      );
    }
    final names = {'product': product.name, 'packaging': packaging.name};
    if (packaging.productId != product.id ||
        packaging.deletedAt != null ||
        !packaging.isActive ||
        packaging.type.name == _saleOnly ||
        product.deletedAt != null ||
        !product.isActive) {
      throw AppError.business(
        message: AppStrings.replace(PurchasesStrings.packagingNotBought, names),
        code: 'unavailable',
        context: 'recordPurchase',
      );
    }
    if (packaging.factor != line.factor) {
      throw AppError.business(
        message: AppStrings.replace(PurchasesStrings.packagingChanged, names),
        code: 'BR-06',
        context: 'recordPurchase',
      );
    }
    return (
      id: product.id,
      currentStock: product.currentStock,
      averageCost: product.averageCost,
    );
  }

  int _now() => _clock.now().millisecondsSinceEpoch;
}
