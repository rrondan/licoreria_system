import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/datasources/base_local_data_source.dart';
import 'package:licoreria_system/core/utils/clock.dart';
import 'package:licoreria_system/core/utils/id_generator.dart';

/// Stock movements and the cache they feed — BR-60 and INV-18.
///
/// **`stock_movements` is the source of truth for inventory; `products.current_stock`
/// is a derived cache.** The two are written in the same transaction, and
/// [recalculateStock] rebuilds the cache from the movements when they disagree.
/// INV-18 calls this the most important invariant in the system and the least
/// verifiable, because it is an aggregation and no constraint reaches it.
///
/// **Why this sits in `core/` and not in a feature.** Four callers write movements
/// today, each inside its own transaction: the demo seed, which records
/// `opening_stock`; the sales datasource, each sale's movements and its void's
/// (BR-21, BR-24); the purchases one, what comes in (BR-60) and the empties handed
/// to the supplier, which go out (BR-32); and the catalog one,
/// the counts and the exits without a sale (BR-65, BR-62). A feature cannot import
/// another feature (CLAUDE.md, Architecture), so the one writer of movements has to
/// be shared. When Phase 4 builds the `inventory` slice, its screens read from here
/// too rather than moving it.
///
/// **Every movement leaves its `sync_outbox` row** (ADR-0029 rule 3: movements
/// travel, `current_stock` does not), written by [OutboxWriter] inside the same
/// transaction. The cache update writes none: the other side rebuilds it from the
/// movements. Closed D14 on 2026-12-10.
///
/// **Every timestamp comes from the injected [Clock]** (closed D13 here on
/// 2026-12-10), so a test can pin what it writes.
@lazySingleton
class InventoryLocalDataSource extends BaseLocalDataSource {
  const InventoryLocalDataSource(super.database, this._clock, this._outbox);

  final Clock _clock;
  final OutboxWriter _outbox;

  /// Records a movement and updates the product's cached stock, atomically.
  ///
  /// One transaction, because a movement without its cache update is the shape
  /// INV-18 exists to forbid, and a cache update without its movement is worse: the
  /// number would be unexplainable and `recalculateStock` would silently revert it.
  /// Called inside a caller's transaction — a sale's — it joins it, so the sale
  /// and its movements commit or roll back together.
  Future<void> recordMovement({
    required String productId,
    required String type,
    required int baseQuantity,
    required int occurredAt,
    String? packagingId,
    int? packagingQuantity,
    int? baseUnitCost,
    String? referenceType,
    String? referenceId,
    String? reason,
  }) {
    return transaction(() async {
      final now = _now();

      final movement = await database
          .into(database.stockMovementsTable)
          .insertReturning(
            StockMovementsTableCompanion.insert(
              id: Value(IdGenerator.newId()),
              productId: productId,
              type: type,
              baseQuantity: baseQuantity,
              packagingId: Value(packagingId),
              packagingQuantity: Value(packagingQuantity),
              baseUnitCost: Value(baseUnitCost),
              referenceType: Value(referenceType),
              referenceId: Value(referenceId),
              reason: Value(reason),
              occurredAt: occurredAt,
              createdAt: now,
              updatedAt: now,
            ),
          );

      // Signed arithmetic on the cache rather than a re-aggregation: it is the
      // same result and it is O(1). Stock is allowed to go negative — that means
      // goods left without being recorded, and it is shown highlighted rather than
      // clamped (BR-23). `customUpdate` with `updates:` rather than a bare
      // statement, so the streams watching `products` — the sales screen's stock
      // warning among them — see the new figure.
      await database.customUpdate(
        'UPDATE products SET current_stock = current_stock + ?, updated_at = ? '
        'WHERE id = ?',
        variables: [
          Variable<int>(baseQuantity),
          Variable<int>(now),
          Variable<String>(productId),
        ],
        updates: {database.productsTable},
      );

      await _outbox.write(
        entity: 'stock_movements',
        entityId: movement.id,
        operation: 'insert',
        payload: {
          'id': movement.id,
          'productId': movement.productId,
          'type': movement.type,
          'baseQuantity': movement.baseQuantity,
          'packagingId': movement.packagingId,
          'packagingQuantity': movement.packagingQuantity,
          'baseUnitCost': movement.baseUnitCost,
          'referenceType': movement.referenceType,
          'referenceId': movement.referenceId,
          'reason': movement.reason,
          'occurredAt': movement.occurredAt,
          'createdAt': movement.createdAt,
          'updatedAt': movement.updatedAt,
          'deletedAt': movement.deletedAt,
        },
      );
    }, context: 'recordMovement');
  }

  /// Rebuilds `products.current_stock` from the movements — the safety net INV-18
  /// requires alongside the transactional guarantee.
  ///
  /// Returns how many products it had to correct, which is the number worth showing:
  /// zero means the cache and the movements agree, and anything else is a defect
  /// that has already happened.
  ///
  /// Only rows whose value actually differs are written. Rewriting all of them would
  /// churn `updated_at` on every product, and in Phase 6 that would mean an outbox
  /// entry per product per run — a sync storm produced by a maintenance command.
  Future<int> recalculateStock() {
    return transaction(() async {
      final now = _now();

      // Deleted movements are excluded, matching the derivation rule in
      // `01-data-model.md`: current_stock is the sum over the product's
      // **non-deleted** movements.
      const sumOfMovements = '''
        COALESCE((
          SELECT SUM(base_quantity) FROM stock_movements
          WHERE stock_movements.product_id = products.id
            AND stock_movements.deleted_at IS NULL
        ), 0)
      ''';

      return database.customUpdate(
        'UPDATE products SET current_stock = $sumOfMovements, updated_at = ? '
        'WHERE current_stock != $sumOfMovements',
        variables: [Variable<int>(now)],
        updates: {database.productsTable},
      );
    }, context: 'recalculateStock');
  }

  int _now() => _clock.now().millisecondsSinceEpoch;
}
