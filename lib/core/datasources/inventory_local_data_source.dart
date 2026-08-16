import 'package:drift/drift.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/datasources/base_local_data_source.dart';
import 'package:licoreria_system/core/utils/id_generator.dart';

/// Stock movements and the cache they feed — BR-60 and INV-18.
///
/// **`stock_movements` is the source of truth for inventory; `products.current_stock`
/// is a derived cache.** The two are written in the same transaction, and
/// [recalculateStock] rebuilds the cache from the movements when they disagree.
/// INV-18 calls this the most important invariant in the system and the least
/// verifiable, because it is an aggregation and no constraint reaches it.
///
/// **Why this sits in `core/` and not in a feature.** There is no `inventory` slice
/// yet — it arrives in Phase 4 — but INV-18 is a Phase 0 invariant in both
/// `04-invariants.md` and `roadmap.md`, and the Phase 0 seed writes `opening_stock`
/// movements that have to leave the cache consistent. Neither needs catalog writing,
/// which is what the Phase 0 / Phase 1 cut actually separates. When Phase 4 builds
/// the slice, this moves to `features/inventory/data/datasources/` and gains the rest
/// of its methods.
class InventoryLocalDataSource extends BaseLocalDataSource {
  const InventoryLocalDataSource(super.database);

  /// Records a movement and updates the product's cached stock, atomically.
  ///
  /// One transaction, because a movement without its cache update is the shape
  /// INV-18 exists to forbid, and a cache update without its movement is worse: the
  /// number would be unexplainable and `recalculateStock` would silently revert it.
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
      final now = DateTime.now().toUtc().millisecondsSinceEpoch;

      await database
          .into(database.stockMovementsTable)
          .insert(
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
      // clamped (BR-23).
      await database.customStatement(
        'UPDATE products SET current_stock = current_stock + ?, updated_at = ? '
        'WHERE id = ?',
        [baseQuantity, now, productId],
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
      final now = DateTime.now().toUtc().millisecondsSinceEpoch;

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
}
