import 'package:drift/drift.dart';
import 'package:licoreria_system/core/database/seeds/regulatory_parameters.dart';
import 'package:licoreria_system/core/database/tables/cash_movements_table.dart';
import 'package:licoreria_system/core/database/tables/cash_sessions_table.dart';
import 'package:licoreria_system/core/database/tables/categories_table.dart';
import 'package:licoreria_system/core/database/tables/customers_table.dart';
import 'package:licoreria_system/core/database/tables/packaging_returnables_table.dart';
import 'package:licoreria_system/core/database/tables/packagings_table.dart';
import 'package:licoreria_system/core/database/tables/parameters_table.dart';
import 'package:licoreria_system/core/database/tables/print_queue_table.dart';
import 'package:licoreria_system/core/database/tables/products_table.dart';
import 'package:licoreria_system/core/database/tables/purchase_lines_table.dart';
import 'package:licoreria_system/core/database/tables/purchases_table.dart';
import 'package:licoreria_system/core/database/tables/sale_lines_table.dart';
import 'package:licoreria_system/core/database/tables/sale_payments_table.dart';
import 'package:licoreria_system/core/database/tables/sales_table.dart';
import 'package:licoreria_system/core/database/tables/stock_movements_table.dart';
import 'package:licoreria_system/core/database/tables/store_table.dart';
import 'package:licoreria_system/core/database/tables/suppliers_table.dart';
import 'package:licoreria_system/core/database/tables/sync_outbox_table.dart';
import 'package:licoreria_system/core/database/tables/tab_movements_table.dart';
import 'package:licoreria_system/core/database/tables/users_table.dart';
// Everything a table definition *mentions* has to be imported here as well, not
// only in the file that declares the table. `app_database.g.dart` is a `part` of
// this library, so it resolves names against these imports — the table files' own
// imports are invisible to it. That covers the three catalog entities and the enum
// behind `@UseRowClass`, and `IdGenerator`, which the mixin passes to
// `clientDefault`.
//
// Worth knowing because of how it fails: the generated code compiles to
// `invalid-type` or an undefined getter, and **`flutter analyze` stays silent while
// `flutter test` does not**. Measured, not assumed — analyze reported no issues on
// exactly this state twice.
import 'package:licoreria_system/core/utils/id_generator.dart';
import 'package:licoreria_system/features/catalog/domain/entities/category.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_returnable.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_type.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product.dart';

part 'app_database.g.dart';

/// The single database — **the only source of truth in this system**.
///
/// One schema, one `schemaVersion`, one `MigrationStrategy` for all twenty tables.
/// They are not split per feature, and that is deliberate: a migration is atomic over
/// the whole database, not over one slice, so a per-feature schema could not be
/// versioned as a unit.
///
/// **Every schema change goes through `/drift-migration`, without exception**
/// (ADR-0025): bump the version by one, add the step, dump to `drift_schemas/`, and
/// write the migration test that proves the *data* survived — not merely that the
/// shape is right, which is the part drift already guarantees.
///
/// This is the one place in the project where a mistake is irreversible and destroys
/// a real business's records, with tax implications. The automatic backup that
/// guards it does **not** live here; see `DatabaseBackup`, and the note on
/// `beforeOpen` below for why it cannot.
@DriftDatabase(
  tables: [
    // Store and configuration
    StoreTable,
    ParametersTable,
    // Users — ADR-0036, schema v3
    UsersTable,
    // Catalog
    CategoriesTable,
    ProductsTable,
    PackagingsTable,
    PackagingReturnablesTable,
    // Suppliers and purchases
    SuppliersTable,
    PurchasesTable,
    PurchaseLinesTable,
    // Sales
    SalesTable,
    SaleLinesTable,
    SalePaymentsTable,
    // Cash
    CashSessionsTable,
    CashMovementsTable,
    // Customers and tab
    CustomersTable,
    TabMovementsTable,
    // Inventory
    StockMovementsTable,
    // Local infrastructure
    PrintQueueTable,
    SyncOutboxTable,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// The version the code expects. Read by `DatabaseBackup` **before** the file is
  /// opened, to decide whether a migration is about to run.
  static const int latestSchemaVersion = 3;

  @override
  int get schemaVersion => latestSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();

      // The eight regulatory rows are part of a working database, not demo data:
      // without them nothing can answer whether the monthly NRUS threshold is
      // close. They do not depend on --dart-define=SEED.
      await RegulatoryParameters.apply(
        this,
        now: DateTime.now().toUtc().millisecondsSinceEpoch,
      );
    },
    onUpgrade: (m, from, to) async {
      // Previous steps are never edited. They already ran on the store's PC.
      if (from < 2) {
        // v1 → v2 — INV-08's second clause (no repeated returnable within one
        // packaging) moves from repository-only code to a partial unique index,
        // decided 2026-08-16. The table itself has no other change, so this is
        // an index creation, not a data migration: nothing to backfill.
        await m.createIndex(
          Index(
            'idx_packaging_returnable',
            'CREATE UNIQUE INDEX idx_packaging_returnable '
                'ON packaging_returnables(packaging_id, returnable_product_id) '
                'WHERE deleted_at IS NULL',
          ),
        );
      }
      // Guarded on `to` as well: the migration tests stop at an intermediate
      // version, and a step must not run past the version it was asked for.
      if (from < 3 && to >= 3) {
        // v2 → v3 — users and "who did it" (ADR-0036, BR-112), decided 2026-12-09.
        //
        // One transaction for the whole step: if any part fails, nothing of v3 is
        // left behind, the file stays at v2, and the next launch retries from a
        // clean v2. That is what makes the step safe to run again.
        //
        // Foreign keys off for the rebuild, as SQLite's table-rebuild procedure
        // requires. alterTable would do it itself, but the pragma is a no-op inside
        // a transaction, so it has to happen here. beforeOpen turns them back on,
        // and the foreign_key_check at the end is what proves nothing dangles.
        await customStatement('PRAGMA foreign_keys = OFF');
        await transaction(() async {
          await m.createTable(usersTable);

          // Nullable and defaulted columns: plain ALTER TABLE ADD COLUMN, so the
          // catalog rows are untouched. Products that predate users keep a null
          // creator and are not pending review.
          await m.addColumn(productsTable, productsTable.pendingReview);
          await m.addColumn(productsTable, productsTable.createdByUserId);

          // `NOT NULL` with no default cannot be added by ALTER TABLE, so these
          // four are rebuilt. That is only sound because they are empty: Phase 2
          // is the phase that starts writing them. If one is not, the step stops
          // here and rolls back rather than inventing who made a sale.
          //
          // The `NULL` transformers say the same thing a second time: on an empty
          // table they copy nothing, and on a non-empty one SQLite would reject
          // the copy on the NOT NULL constraint.
          for (final table in <TableInfo<Table, Object?>>[
            salesTable,
            cashSessionsTable,
            cashMovementsTable,
            purchasesTable,
          ]) {
            await _requireEmptyBeforeRebuild(table);
          }
          await m.alterTable(
            TableMigration(
              salesTable,
              newColumns: [salesTable.userId, salesTable.voidedByUserId],
              columnTransformer: {salesTable.userId: _noUser},
            ),
          );
          await m.alterTable(
            TableMigration(
              cashSessionsTable,
              newColumns: [
                cashSessionsTable.openedByUserId,
                cashSessionsTable.closedByUserId,
              ],
              columnTransformer: {cashSessionsTable.openedByUserId: _noUser},
            ),
          );
          await m.alterTable(
            TableMigration(
              cashMovementsTable,
              newColumns: [cashMovementsTable.userId],
              columnTransformer: {cashMovementsTable.userId: _noUser},
            ),
          );
          await m.alterTable(
            TableMigration(
              purchasesTable,
              newColumns: [
                purchasesTable.userId,
                purchasesTable.authorizedByUserId,
              ],
              columnTransformer: {purchasesTable.userId: _noUser},
            ),
          );

          final dangling = await customSelect('PRAGMA foreign_key_check').get();
          if (dangling.isNotEmpty) {
            throw StateError(
              'Schema v3 left ${dangling.length} rows pointing at nothing; '
              'rolled back.',
            );
          }
        });
      }
    },
    beforeOpen: (details) async {
      // SQLite has foreign keys **off by default**, per connection. Without this
      // line every `references()` in the schema is documentation: a sale line
      // could point at a product that does not exist and nothing would object.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// What the v3 rebuild copies into a "who did it" column: nothing, because there
  /// is no one to name. See the step for why that is safe.
  static const Expression<String> _noUser = CustomExpression<String>('NULL');

  /// The guard on the v3 rebuild: a table about to gain a `NOT NULL` column with
  /// no value to fill it must have no rows to fill.
  Future<void> _requireEmptyBeforeRebuild(TableInfo<Table, Object?> table) async {
    final count = await customSelect(
      'SELECT COUNT(*) AS c FROM ${table.actualTableName}',
    ).getSingle();
    final rows = count.read<int>('c');
    if (rows > 0) {
      throw StateError(
        'Schema v3 cannot add "who did it" to ${table.actualTableName}: it holds '
        '$rows rows and there is no record of who created them. Nothing was '
        'changed; the backup taken before opening is intact.',
      );
    }
  }
}
