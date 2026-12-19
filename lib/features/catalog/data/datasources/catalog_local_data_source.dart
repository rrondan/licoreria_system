import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/datasources/base_local_data_source.dart';
import 'package:licoreria_system/core/datasources/cash_session_local_data_source.dart';
import 'package:licoreria_system/core/datasources/inventory_local_data_source.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/clock.dart';
import 'package:licoreria_system/core/utils/search_text.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/data/datasources/catalog_outbox_serializer.dart';
import 'package:licoreria_system/features/catalog/domain/entities/category.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_returnable.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product_with_packagings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/stock_exit_type.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/packaging_default_rule.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/stock_exit_rules.dart';

/// The catalog's only conversation with drift.
///
/// Extends [BaseLocalDataSource] so every failure goes through one mapping
/// (ADR-0009), and catches concrete types only — `on Exception catch` is forbidden
/// here by rule 5, which is the rule the reference project's single deviant
/// datasource broke while also abandoning the pattern entirely.
@lazySingleton
class CatalogLocalDataSource extends BaseLocalDataSource {
  const CatalogLocalDataSource(
    super.database,
    this._clock,
    this._outbox,
    this._inventory,
    this._sessions,
  );

  /// What time it is; every timestamp written here comes from it.
  final Clock _clock;

  /// Each write's `sync_outbox` row, inside the same transaction (ADR-0029).
  final OutboxWriter _outbox;

  /// The one writer of stock movements (BR-60, INV-18).
  final InventoryLocalDataSource _inventory;

  /// The open cash session, where a paid external withdrawal goes (BR-63).
  final CashSessionLocalDataSource _sessions;

  /// Live products with their live packagings.
  ///
  /// A single joined query rather than one watch per table: drift watches every
  /// table the query touches, so this re-emits on a change to either — which is
  /// what the screen needs, since a price change is a packaging change.
  ///
  /// `leftOuterJoin` rather than an inner join on purpose. A product with no
  /// packaging should not vanish from the catalog: INV-02 says it cannot exist, but
  /// its enforcing code is Phase 1, and a read path that silently hides broken data
  /// is how broken data survives.
  Stream<List<ProductWithPackagings>> watchCatalog() {
    final products = database.productsTable;
    final packagings = database.packagingsTable;

    final query =
        database.select(products).join([
            leftOuterJoin(
              packagings,
              packagings.productId.equalsExp(products.id) &
                  packagings.deletedAt.isNull(),
            ),
          ])
          ..where(products.deletedAt.isNull())
          ..orderBy([
            OrderingTerm(expression: products.id),
            OrderingTerm(expression: packagings.factor),
          ]);

    return query.watch().map(_group);
  }

  /// The product owning the packaging with this exact barcode.
  ///
  /// Soft-deleted packagings are excluded, which matters more than it looks: the
  /// partial unique index that enforces INV-04 also excludes them, so a deleted
  /// packaging releases its barcode and a query that still saw it would report a
  /// duplicate that the schema deliberately allows.
  Future<ProductWithPackagings?> findByBarcode(String barcode) {
    return guard(() async {
      final packagings = database.packagingsTable;

      final matches =
          await (database.select(packagings)..where(
                (row) => row.barcode.equals(barcode) & row.deletedAt.isNull(),
              ))
              .get();

      if (matches.isEmpty) return null;

      if (matches.length > 1) {
        // BR-04: a scan can never return two packagings, and when it does that is
        // a data error to report rather than resolve by picking the first. The
        // partial unique index makes this unreachable; it is checked anyway
        // because the rule says "must be reported" and an unreachable branch is
        // cheaper than the alternative reading of that sentence.
        throw AppErrorFactories.persistenceDuplicate(
          code: 'BR-04',
          context: 'findByBarcode',
        );
      }

      final packaging = matches.single;
      final product =
          await (database.select(database.productsTable)..where(
                (row) =>
                    row.id.equals(packaging.productId) & row.deletedAt.isNull(),
              ))
              .getSingleOrNull();

      if (product == null) return null;

      final siblings =
          await (database.select(packagings)
                ..where(
                  (row) =>
                      row.productId.equals(product.id) & row.deletedAt.isNull(),
                )
                ..orderBy([(row) => OrderingTerm(expression: row.factor)]))
              .get();

      return ProductWithPackagings(product: product, packagings: siblings);
    }, context: 'findByBarcode');
  }

  /// Every live returnable link on [productId]'s packagings, keyed by
  /// packaging id. A packaging with no links has no key.
  ///
  /// What the product form seeds its draft with. [saveProduct] *replaces* the
  /// links of every packaging named in its map, so a form that started from
  /// an empty map deleted the stored links of any packaging it merely re-saved
  /// (INV-08 data loss, PR #1 review, 2026-12-08).
  Future<Map<String, List<PackagingReturnable>>> findReturnableLinks(
    String productId,
  ) {
    return guard(() async {
      final links = database.packagingReturnablesTable;
      final packagings = database.packagingsTable;

      final rows =
          await (database.select(links).join([
                  innerJoin(
                    packagings,
                    packagings.id.equalsExp(links.packagingId),
                  ),
                ])
                ..where(
                  packagings.productId.equals(productId) &
                      packagings.deletedAt.isNull() &
                      links.deletedAt.isNull(),
                )
                ..orderBy([OrderingTerm(expression: links.createdAt)]))
              .get();

      final byPackaging = <String, List<PackagingReturnable>>{};
      for (final row in rows) {
        final link = row.readTable(links);
        (byPackaging[link.packagingId] ??= []).add(link);
      }
      return byPackaging;
    }, context: 'findReturnableLinks');
  }

  /// The live packagings that link [returnableProductId] as one of their
  /// returnables, each under its own product — BR-31 read backwards.
  ///
  /// Only the linking packagings are listed under each product, not all of
  /// them: this answers "what would lose this envase", which is what the
  /// un-flag confirmation shows (D6.1, 2026-12-09).
  ///
  /// Two differences from what [saveProduct] then removes, both on purpose:
  /// - This list skips links whose packaging or product is soft-deleted,
  ///   because the shopkeeper cannot see those rows. The cascade still
  ///   deletes them: a dangling link to a product that stopped being
  ///   returnable would break INV-08 all the same.
  /// - It is a snapshot. A link added after the confirmation dialog was shown
  ///   is removed by the cascade without having been listed. Acceptable on one
  ///   PC with one open form at a time.
  Future<List<ProductWithPackagings>> findPackagingsLinkingTo(
    String returnableProductId,
  ) {
    return guard(() async {
      final links = database.packagingReturnablesTable;
      final packagings = database.packagingsTable;
      final products = database.productsTable;

      final rows =
          await (database.select(links).join([
                  innerJoin(
                    packagings,
                    packagings.id.equalsExp(links.packagingId),
                  ),
                  innerJoin(
                    products,
                    products.id.equalsExp(packagings.productId),
                  ),
                ])
                ..where(
                  links.returnableProductId.equals(returnableProductId) &
                      links.deletedAt.isNull() &
                      packagings.deletedAt.isNull() &
                      products.deletedAt.isNull(),
                )
                ..orderBy([
                  OrderingTerm(expression: products.id),
                  OrderingTerm(expression: packagings.factor),
                ]))
              .get();

      final byProduct = <String, ProductWithPackagings>{};
      for (final row in rows) {
        final product = row.readTable(products);
        final packaging = row.readTable(packagings);
        final entry = byProduct[product.id];
        byProduct[product.id] = entry == null
            ? ProductWithPackagings(product: product, packagings: [packaging])
            : entry.copyWith(packagings: [...entry.packagings, packaging]);
      }
      return _byName(byProduct.values);
    }, context: 'findPackagingsLinkingTo');
  }

  /// Creates or updates [product], upserts [packagings] and replaces the
  /// returnable links of every packaging named in
  /// [returnableLinksByPackagingId] — all in one transaction (ADR-0024), and
  /// the mechanism behind INV-02.
  ///
  /// `SaveProductUseCase` already validated INV-01, INV-02, INV-05 and INV-07
  /// against the assembled aggregate before this was ever called. What this
  /// method adds is what only a live query can check: **INV-08's first
  /// clause**, that every `returnableProductId` actually points at a live
  /// product with `isReturnable = true`.
  Future<ProductWithPackagings> saveProduct({
    required Product product,
    required bool isNew,
    required List<Packaging> packagings,
    required Map<String, List<PackagingReturnable>>
    returnableLinksByPackagingId,
  }) {
    return transaction(() async {
      await _checkReturnableLinks(returnableLinksByPackagingId);

      final Product stored;
      if (isNew) {
        await database
            .into(database.productsTable)
            .insert(product.toInsertable());
        stored = product;
      } else {
        // Only what the edit form owns, plus `updated_at`. Replacing the whole
        // row wrote back the form's *opening* snapshot: stock and average cost
        // moved by a sale or a purchase while the form was open would be
        // reverted, the activation toggle on the listing undone, and
        // `updated_at` never moved — which Phase 6's last-write-wins relies on
        // (PR #1 review, 2026-12-08).
        await (database.update(
          database.productsTable,
        )..where((row) => row.id.equals(product.id))).write(
          ProductsTableCompanion(
            name: Value(product.name),
            categoryId: Value(product.categoryId),
            reorderLevel: Value(product.reorderLevel),
            isReturnable: Value(product.isReturnable),
            isChillable: Value(product.isChillable),
            // BR-114: the administrator saving it is what clears the mark.
            // The use case decides the value; the creator is never rewritten.
            pendingReview: Value(product.pendingReview),
            updatedAt: Value(_now()),
          ),
        );
        stored = await (database.select(
          database.productsTable,
        )..where((row) => row.id.equals(product.id))).getSingle();
      }
      await _outbox.write(
        entity: 'products',
        entityId: product.id,
        operation: isNew ? 'insert' : 'update',
        payload: CatalogOutboxSerializer.product(stored),
      );

      final existingPackagingRows = await (database.select(
        database.packagingsTable,
      )..where((row) => row.productId.equals(product.id))).get();
      final existingPackagingIds = existingPackagingRows
          .map((row) => row.id)
          .toSet();

      // D46.4: the default given up first. The rows below are written in the
      // draft's order, which follows `factor`, and `idx_packaging_default` is
      // checked on each one: moving the default from a crate to the unit
      // wrote the unit as default while the crate still was, and the save was
      // refused. Only a packaging the draft writes again is touched, so its
      // outbox row is the one written below.
      final givingUpDefault = [
        for (final packaging in packagings)
          if (!packaging.isDefault &&
              existingPackagingIds.contains(packaging.id))
            packaging.id,
      ];
      if (givingUpDefault.isNotEmpty) {
        await (database.update(database.packagingsTable)..where(
              (row) =>
                  row.id.isIn(givingUpDefault) & row.isDefault.equals(true),
            ))
            .write(const PackagingsTableCompanion(isDefault: Value(false)));
      }

      // The same for the flag, and for `idx_packaging_factor` (INV-03): since
      // D45.3 a packaging is switched off in this save, so another one can
      // take its factor in the same draft and be written before it.
      final switchedOff = [
        for (final packaging in packagings)
          if (!packaging.isActive &&
              existingPackagingIds.contains(packaging.id))
            packaging.id,
      ];
      if (switchedOff.isNotEmpty) {
        await (database.update(database.packagingsTable)..where(
              (row) => row.id.isIn(switchedOff) & row.isActive.equals(true),
            ))
            .write(const PackagingsTableCompanion(isActive: Value(false)));
      }

      for (final packaging in packagings) {
        final packagingIsNew = !existingPackagingIds.contains(packaging.id);
        if (packagingIsNew) {
          await database
              .into(database.packagingsTable)
              .insert(packaging.toInsertable());
        } else {
          await database
              .update(database.packagingsTable)
              .replace(packaging.toInsertable());
        }
        await _outbox.write(
          entity: 'packagings',
          entityId: packaging.id,
          operation: packagingIsNew ? 'insert' : 'update',
          payload: CatalogOutboxSerializer.packaging(packaging),
        );
      }

      for (final entry in returnableLinksByPackagingId.entries) {
        await _replaceReturnableLinks(entry.key, entry.value);
      }

      // Last, on purpose: the form's draft links are written back above, and
      // they include the product's own packagings, which may link to the
      // product itself. Cascading before that would let the draft re-insert a
      // link to a product that just stopped being returnable (INV-08, PR #2
      // review B1).
      if (!isNew && !product.isReturnable) {
        await _unlinkFromEveryPackaging(product.id);
      }

      final freshPackagings =
          await (database.select(database.packagingsTable)
                ..where(
                  (row) =>
                      row.productId.equals(product.id) & row.deletedAt.isNull(),
                )
                ..orderBy([(row) => OrderingTerm(expression: row.factor)]))
              .get();

      return ProductWithPackagings(
        product: stored,
        packagings: freshPackagings,
      );
    }, context: 'saveProduct');
  }

  /// INV-08's code half: every linked product must be live and
  /// `isReturnable = true`. Checked once for the whole batch rather than per
  /// link, so a form with several returnables costs one query, not N.
  Future<void> _checkReturnableLinks(
    Map<String, List<PackagingReturnable>> returnableLinksByPackagingId,
  ) async {
    final linkedIds = returnableLinksByPackagingId.values
        .expand((links) => links)
        .map((link) => link.returnableProductId)
        .toSet();
    if (linkedIds.isEmpty) return;

    final returnables =
        await (database.select(database.productsTable)..where(
              (row) =>
                  row.id.isIn(linkedIds) &
                  row.isReturnable.equals(true) &
                  row.deletedAt.isNull(),
            ))
            .get();
    final validIds = returnables.map((row) => row.id).toSet();
    final invalid = linkedIds.difference(validIds);

    if (invalid.isNotEmpty) {
      throw const AppError.business(
        message: CatalogStrings.validationReturnableLinkNotReturnable,
        code: 'INV-08',
        context: 'saveProduct',
      );
    }
  }

  /// INV-08's first clause, from the other side: a product that is no longer
  /// returnable cannot stay linked as one. Removes every link pointing at
  /// [productId], with its outbox row, inside [saveProduct]'s transaction.
  ///
  /// Decided 2026-12-09 (D6.1): un-flagging **cascades** rather than being
  /// blocked — after the shopkeeper confirms it in the product form, which
  /// lists the packagings that would lose this envase first. A hard delete,
  /// for the same reason as [_replaceReturnableLinks]: a link carries no
  /// history a sale line could reference. Running when there is nothing to
  /// remove costs one indexed query.
  Future<void> _unlinkFromEveryPackaging(String productId) async {
    final linked =
        await (database.select(database.packagingReturnablesTable)..where(
              (row) =>
                  row.returnableProductId.equals(productId) &
                  row.deletedAt.isNull(),
            ))
            .get();

    if (linked.isEmpty) return;

    // One statement for the whole set; the outbox still gets a row per link.
    await (database.delete(
      database.packagingReturnablesTable,
    )..where((row) => row.id.isIn(linked.map((link) => link.id)))).go();
    for (final link in linked) {
      await _outbox.write(
        entity: 'packaging_returnables',
        entityId: link.id,
        operation: 'delete',
        payload: {'id': link.id},
      );
    }
  }

  /// Replaces [packagingId]'s returnable links with exactly [desired]: removes
  /// what is no longer there, updates what changed, inserts what is new.
  ///
  /// A hard delete for the removed ones — unlike a packaging, a link carries no
  /// history a sale line could reference, so nothing downstream needs it to
  /// survive as a soft-deleted row.
  Future<void> _replaceReturnableLinks(
    String packagingId,
    List<PackagingReturnable> desired,
  ) async {
    final existing =
        await (database.select(database.packagingReturnablesTable)..where(
              (row) =>
                  row.packagingId.equals(packagingId) & row.deletedAt.isNull(),
            ))
            .get();
    final existingIds = existing.map((row) => row.id).toSet();
    final desiredIds = desired.map((link) => link.id).toSet();

    for (final id in existingIds.difference(desiredIds)) {
      await (database.delete(
        database.packagingReturnablesTable,
      )..where((row) => row.id.equals(id))).go();
      await _outbox.write(
        entity: 'packaging_returnables',
        entityId: id,
        operation: 'delete',
        payload: {'id': id},
      );
    }

    for (final link in desired) {
      final linkIsNew = !existingIds.contains(link.id);
      if (linkIsNew) {
        await database
            .into(database.packagingReturnablesTable)
            .insert(link.toInsertable());
      } else {
        await database
            .update(database.packagingReturnablesTable)
            .replace(link.toInsertable());
      }
      await _outbox.write(
        entity: 'packaging_returnables',
        entityId: link.id,
        operation: linkIsNew ? 'insert' : 'update',
        payload: CatalogOutboxSerializer.returnableLink(link),
      );
    }
  }

  /// BR-65: brings the product's stock to [countedUnits] with one movement, and
  /// answers the difference recorded.
  ///
  /// The difference is taken from the stock **inside this transaction**, so what
  /// moved while she was counting does not leave the stock off her figure. With
  /// none, nothing is written.
  ///
  /// The first count of a product is its `opening_stock`; a later one is an
  /// `adjustment`, which carries a reason (INV-19). A deleted `opening_stock`
  /// does not count.
  Future<int> recordStocktake(String productId, int countedUnits) {
    return transaction(() async {
      final product =
          await (database.select(database.productsTable)..where(
                (row) => row.id.equals(productId) & row.deletedAt.isNull(),
              ))
              .getSingleOrNull();
      if (product == null) {
        throw const AppError.business(
          message: CatalogStrings.productNotFound,
          code: null,
          context: 'recordStocktake',
        );
      }
      // Only active products are counted: the button is hidden for the others,
      // and this is the line behind it.
      if (!product.isActive) {
        throw const AppError.business(
          message: CatalogStrings.stocktakeInactive,
          code: 'BR-65',
          context: 'recordStocktake',
        );
      }
      final difference = countedUnits - product.currentStock;
      if (difference == 0) return 0;

      final openings =
          await (database.select(database.stockMovementsTable)..where(
                (row) =>
                    row.productId.equals(productId) &
                    row.type.equals('opening_stock') &
                    row.deletedAt.isNull(),
              ))
              .get();
      final isFirstCount = openings.isEmpty;

      await _inventory.recordMovement(
        productId: productId,
        type: isFirstCount ? 'opening_stock' : 'adjustment',
        baseQuantity: difference,
        occurredAt: _now(),
        reason: isFirstCount ? null : 'stocktake',
      );
      return difference;
    }, context: 'recordStocktake');
  }

  /// See `CatalogRepository.recordStockExit`. Everything is read and checked
  /// inside the transaction, and the reason again whatever the caller checked:
  /// the table only refuses a `NULL` (INV-19).
  Future<int> recordStockExit({
    required String productId,
    required StockExitType type,
    required int units,
    required String reason,
    required int? amount,
    required String userId,
  }) {
    const context = 'recordStockExit';
    return transaction(() async {
      final product =
          await (database.select(database.productsTable)..where(
                (row) => row.id.equals(productId) & row.deletedAt.isNull(),
              ))
              .getSingleOrNull();
      if (product == null) {
        throw const AppError.business(
          message: CatalogStrings.productNotFound,
          code: null,
          context: context,
        );
      }
      if (!product.isActive) {
        throw const AppError.business(
          message: CatalogStrings.stockExitInactive,
          code: 'BR-62',
          context: context,
        );
      }
      final unexplained = StockExitRules.reason(reason, context: context);
      if (unexplained != null) throw unexplained;
      final why = reason.trim();

      final paid = type == StockExitType.externalWithdrawal ? amount : null;
      final sessionId = paid == null
          ? null
          : await _requireSessionOfToday(context);

      // Read once for both movements: nothing else ties the goods to the cash
      // that was paid for them.
      final occurredAt = _now();
      await _inventory.recordMovement(
        productId: productId,
        type: type.stored,
        baseQuantity: -units,
        // BR-61: what it cost at that moment, and 0 when it has no cost yet.
        baseUnitCost: product.averageCost,
        occurredAt: occurredAt,
        reason: why,
      );
      if (paid != null && sessionId != null) {
        await _sessions.recordExternalWithdrawal(
          sessionId: sessionId,
          amount: paid,
          reason: why,
          userId: userId,
          occurredAt: occurredAt,
        );
      }
      return product.currentStock - units;
    }, context: context);
  }

  /// The id of the open session of today's business day, the only one cash goes
  /// into (BR-20, BR-76).
  Future<String> _requireSessionOfToday(String context) async {
    final session = await _sessions.openSession();
    if (session == null) {
      throw AppError.business(
        message: CatalogStrings.stockExitNoOpenSession,
        code: 'BR-20',
        context: context,
      );
    }
    if (await _sessions.isFromEarlierDay(session)) {
      throw AppError.business(
        message: CatalogStrings.stockExitEarlierDaySession,
        code: 'BR-76',
        context: context,
      );
    }
    return session.id;
  }

  /// Toggles `products.is_active`. No promotion logic: unlike a packaging, a
  /// product has no "default" for a hidden one to leave behind.
  Future<void> setProductActive(String productId, {required bool isActive}) {
    return transaction(() async {
      final now = _now();
      await (database.update(
        database.productsTable,
      )..where((row) => row.id.equals(productId))).write(
        ProductsTableCompanion(
          isActive: Value(isActive),
          updatedAt: Value(now),
        ),
      );
      await _writeOutboxById(
        entity: 'products',
        entityId: productId,
        operation: 'update',
      );
    }, context: 'setProductActive');
  }

  /// Toggles `packagings.is_active`. Refuses to deactivate a product's only
  /// remaining active packaging, and promotes another active packaging to
  /// default when the one being deactivated held that role — INV-01's "at
  /// least one" half.
  Future<void> setPackagingActive(
    String packagingId, {
    required bool isActive,
  }) {
    return transaction(() async {
      final packaging = await (database.select(
        database.packagingsTable,
      )..where((row) => row.id.equals(packagingId))).getSingleOrNull();
      if (packaging == null) {
        throw const AppError.business(
          message: CatalogStrings.packagingNotFound,
          code: null,
          context: 'setPackagingActive',
        );
      }

      if (!isActive) {
        final activeSiblings =
            await (database.select(database.packagingsTable)..where(
                  (row) =>
                      row.productId.equals(packaging.productId) &
                      row.isActive.equals(true) &
                      row.deletedAt.isNull(),
                ))
                .get();
        if (activeSiblings.length <= 1) {
          throw const AppError.business(
            message: CatalogStrings.validationCannotDeactivateLastPackaging,
            code: 'INV-02',
            context: 'setPackagingActive',
          );
        }
      }

      final now = _now();
      final loseDefault = !isActive && packaging.isDefault;
      await (database.update(
        database.packagingsTable,
      )..where((row) => row.id.equals(packagingId))).write(
        PackagingsTableCompanion(
          isActive: Value(isActive),
          isDefault: loseDefault ? const Value(false) : const Value.absent(),
          updatedAt: Value(now),
        ),
      );

      await _writeOutboxById(
        entity: 'packagings',
        entityId: packagingId,
        operation: 'update',
      );

      if (loseDefault) {
        // Read after the write above, so the packaging set aside is no
        // longer a candidate. The rule is the one the product form's draft
        // follows (D46.2).
        final siblings = await (database.select(
          database.packagingsTable,
        )..where((row) => row.productId.equals(packaging.productId))).get();
        final successor = PackagingDefaultRule.successor(siblings);
        if (successor != null) {
          await (database.update(
            database.packagingsTable,
          )..where((row) => row.id.equals(successor.id))).write(
            PackagingsTableCompanion(
              isDefault: const Value(true),
              updatedAt: Value(now),
            ),
          );
          // Its own row: until 2026-12-18 only the packaging set aside had
          // one, and a sync would never have learnt of the new default.
          await _writeOutboxById(
            entity: 'packagings',
            entityId: successor.id,
            operation: 'update',
          );
        }
      }
    }, context: 'setPackagingActive');
  }

  /// Every live category, ordered for the POS grid.
  Stream<List<Category>> watchCategories() {
    final query = database.select(database.categoriesTable)
      ..where((row) => row.deletedAt.isNull())
      ..orderBy([(row) => OrderingTerm(expression: row.sortOrder)]);
    return query.watch();
  }

  Future<Category> createCategory(Category category) {
    return transaction(() async {
      await database
          .into(database.categoriesTable)
          .insert(category.toInsertable());
      await _outbox.write(
        entity: 'categories',
        entityId: category.id,
        operation: 'insert',
        payload: CatalogOutboxSerializer.category(category),
      );
      return category;
    }, context: 'createCategory');
  }

  Future<void> renameCategory(String id, String name) {
    return transaction(() async {
      final now = _now();
      await (database.update(
        database.categoriesTable,
      )..where((row) => row.id.equals(id))).write(
        CategoriesTableCompanion(name: Value(name), updatedAt: Value(now)),
      );
      await _writeOutboxById(
        entity: 'categories',
        entityId: id,
        operation: 'update',
      );
    }, context: 'renameCategory');
  }

  /// Reassigns `sort_order` to match [orderedIds]'s position, in one
  /// transaction — the POS grid order is a single ordering, not a value each
  /// caller computes independently.
  Future<void> reorderCategories(List<String> orderedIds) {
    return transaction(() async {
      final now = _now();
      for (var index = 0; index < orderedIds.length; index++) {
        final id = orderedIds[index];
        await (database.update(
          database.categoriesTable,
        )..where((row) => row.id.equals(id))).write(
          CategoriesTableCompanion(
            sortOrder: Value(index),
            updatedAt: Value(now),
          ),
        );
        await _writeOutboxById(
          entity: 'categories',
          entityId: id,
          operation: 'update',
        );
      }
    }, context: 'reorderCategories');
  }

  int _now() => _clock.now().millisecondsSinceEpoch;

  /// Writes an outbox row for an update that touched only a couple of
  /// columns — cheaper than re-reading the whole row just to serialize it.
  Future<void> _writeOutboxById({
    required String entity,
    required String entityId,
    required String operation,
  }) {
    return _outbox.write(
      entity: entity,
      entityId: entityId,
      operation: operation,
      payload: {'id': entityId},
    );
  }

  /// Folds the joined rows into one aggregate per product.
  ///
  /// The order the query established is preserved by using an insertion-ordered map
  /// and appending: sorting again here would be a second source of truth for
  /// ordering, and the two would eventually disagree.
  List<ProductWithPackagings> _group(List<TypedResult> rows) {
    final byProduct = <String, (Product, List<Packaging>)>{};

    for (final row in rows) {
      final product = row.readTable(database.productsTable);
      final packaging = row.readTableOrNull(database.packagingsTable);

      final entry = byProduct.putIfAbsent(
        product.id,
        () => (product, <Packaging>[]),
      );
      if (packaging != null) entry.$2.add(packaging);
    }

    return _byName([
      for (final entry in byProduct.values)
        ProductWithPackagings(product: entry.$1, packagings: entry.$2),
    ]);
  }

  static List<ProductWithPackagings> _byName(
    Iterable<ProductWithPackagings> entries,
  ) => SearchText.alphabetical(entries, textOf: (entry) => entry.product.name);
}
