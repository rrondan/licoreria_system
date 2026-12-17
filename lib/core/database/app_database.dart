import 'package:drift/drift.dart';
import 'package:licoreria_system/core/database/converters/cash_movement_type_converter.dart';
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
// imports are invisible to it. That covers the catalog and cash entities, their enums
// and converter behind `@UseRowClass`, and `IdGenerator`, which the mixin passes to
// `clientDefault`.
//
// Worth knowing because of how it fails: the generated code compiles to
// `invalid-type` or an undefined getter, and **`flutter analyze` stays silent while
// `flutter test` does not**. Measured, not assumed — analyze reported no issues on
// exactly this state twice.
import 'package:licoreria_system/core/utils/id_generator.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement_type.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_session.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_session_status.dart';
import 'package:licoreria_system/features/catalog/domain/entities/category.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_returnable.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_type.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product.dart';
import 'package:licoreria_system/features/customers/domain/entities/customer.dart';
import 'package:licoreria_system/features/purchases/domain/entities/supplier.dart';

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
  static const int latestSchemaVersion = 8;

  @override
  int get schemaVersion => latestSchemaVersion;

  /// Emits on listen and again after every write to [tables]: the trigger of a
  /// live read that spans several tables (ADR-0022). Each emission then reads
  /// the current state.
  ///
  /// **The table names go into the SQL on purpose.** Drift shares one stream
  /// between queries with the same SQL and variables, whatever their
  /// `readsFrom`. Three datasources once watched a bare `SELECT 1`; they all
  /// got whichever stream subscribed first. Once the shell's cash chip was
  /// mounted first and kept alive, the sale's catalog only woke up on cash
  /// writes, and a product created from the sale never reached its cart
  /// (2026-12-10).
  Stream<void> watchTables(Set<TableInfo<Table, Object?>> tables) {
    final names = [for (final table in tables) table.actualTableName]..sort();
    return customSelect(
      'SELECT 1 /* ${names.join(', ')} */',
      readsFrom: tables,
    ).watch();
  }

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
          // The table as v3 defined it, frozen. `m.createTable(usersTable)` reads
          // the *current* class, so once v4 added two columns it built a v4 table
          // here and the v4 step then failed on a duplicate column. Same rows,
          // same checks, as every v3 database got (fixed 2026-12-09, before v3
          // shipped anywhere but development). A later change to `sales`,
          // `cash_sessions`, `cash_movements` or `purchases` must freeze the
          // `alterTable` calls below the same way.
          await customStatement(_usersTableV3);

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
          // `sales`, `cash_sessions` and `cash_movements` are rebuilt from their
          // v3 text, not from the current classes: v7 and v8 added a column to
          // each, and `alterTable` would copy it out of a v2 table that never
          // had it. All are empty, as the guard above just checked, so dropping
          // them loses nothing; an index goes with its table and is created
          // again.
          await customStatement('DROP TABLE sales');
          await customStatement(_salesTableV3);
          await customStatement('DROP TABLE cash_sessions');
          await customStatement(_cashSessionsTableV3);
          await customStatement(_cashSessionOpenIndexV3);
          await customStatement('DROP TABLE cash_movements');
          await customStatement(_cashMovementsTableV3);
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
      if (from < 4 && to >= 4) {
        // v3 → v4 — the wait after wrong PINs (BR-117), decided 2026-12-09 from
        // the PR #5 review. Two plain ADD COLUMNs, one defaulted and one
        // nullable: existing users start with no failed tries and no wait, which
        // is the truth, since nothing was counted before. No rebuild, no
        // backfill.
        await transaction(() async {
          await m.addColumn(usersTable, usersTable.failedPinAttempts);
          await m.addColumn(usersTable, usersTable.pinLockedUntil);
        });
      }
      if (from < 5 && to >= 5) {
        // v4 → v5 — D10, 2026-12-10: an index on cash_movements.cash_session_id,
        // which the expected-amount SUM and the movement list filter by, now
        // that every cash sale writes a movement. An index creation, not a data
        // migration: no row changes. `IF NOT EXISTS` makes the step safe to run
        // again.
        await m.createIndex(
          Index(
            'idx_cash_movement_session',
            'CREATE INDEX IF NOT EXISTS idx_cash_movement_session '
                'ON cash_movements (cash_session_id)',
          ),
        );
      }
      if (from < 6 && to >= 6) {
        // v5 → v6 — the PR #11 review, 2026-12-11: indexes on the columns the
        // sales list and the void read by — sales by session, lines and
        // payments by sale. Index creations only: no row changes, and
        // `IF NOT EXISTS` makes the step safe to run again.
        await transaction(() async {
          await m.createIndex(
            Index(
              'idx_sale_session',
              'CREATE INDEX IF NOT EXISTS idx_sale_session '
                  'ON sales (cash_session_id)',
            ),
          );
          await m.createIndex(
            Index(
              'idx_sale_line_sale',
              'CREATE INDEX IF NOT EXISTS idx_sale_line_sale '
                  'ON sale_lines (sale_id)',
            ),
          );
          await m.createIndex(
            Index(
              'idx_sale_payment_sale',
              'CREATE INDEX IF NOT EXISTS idx_sale_payment_sale '
                  'ON sale_payments (sale_id)',
            ),
          );
        });
      }
      if (from < 7 && to >= 7) {
        // v6 → v7 — audit of PR #16, S3, decided 2026-12-11: a close stores the
        // `document_threshold` it was made with, so a reprint after the
        // parameter changes shows the same "up to / over" split.
        //
        // Also `sales.boleta_recorded_at` (same PR, before v7 was released):
        // a sale that already has a Boleta takes its `updated_at`.
        //
        // Two nullable ADD COLUMNs; no rebuild. The threshold backfill is scoped to the
        // closes that carry a consolidated Boleta: they take the threshold as
        // it is now, which is what a reprint already used, so no printed
        // figure changes. Closes without a Boleta stay null and keep reading
        // the live parameter. A session still open is not touched: it takes
        // the threshold when it closes.
        //
        // No released code writes `consolidated_boleta_*`, so the backfill
        // only matches development data.
        await transaction(() async {
          await m.addColumn(
            cashSessionsTable,
            cashSessionsTable.consolidatedBoletaThreshold,
          );
          await customStatement(
            'UPDATE cash_sessions SET consolidated_boleta_threshold = '
            "(SELECT value FROM parameters WHERE key = 'document_threshold' "
            'AND deleted_at IS NULL) '
            'WHERE consolidated_boleta_number IS NOT NULL '
            'AND consolidated_boleta_threshold IS NULL',
          );
          await m.addColumn(salesTable, salesTable.boletaRecordedAt);
          await customStatement(
            'UPDATE sales SET boleta_recorded_at = updated_at '
            "WHERE issued_document = 'boleta'",
          );
        });
      }
      if (from < 8 && to >= 8) {
        // v7 → v8 — the tab (F9), decided 2026-12-12: how a payment was made,
        // its session, who recorded each movement and its void (BR-83 to BR-85,
        // BR-112), and the tab payment behind a cash movement.
        //
        // `tab_movements.user_id` is NOT NULL with no value to give it, so the
        // table is rebuilt, from frozen text as v3 does. No version before this
        // one writes it; if it holds a row anyway, the step stops and rolls
        // back rather than inventing who recorded a debt.
        //
        // `cash_movements.tab_movement_id` is a nullable ADD COLUMN: every
        // movement stays as it is.
        await customStatement('PRAGMA foreign_keys = OFF');
        await transaction(() async {
          await _requireEmptyBeforeRebuild(tabMovementsTable, version: 8);
          await customStatement('DROP TABLE tab_movements');
          await customStatement(_tabMovementsTableV8);
          await customStatement(
            'CREATE INDEX idx_tab_movement_customer '
            'ON tab_movements (customer_id)',
          );
          await customStatement(
            'CREATE INDEX idx_tab_movement_session '
            'ON tab_movements (cash_session_id)',
          );
          await m.addColumn(
            cashMovementsTable,
            cashMovementsTable.tabMovementId,
          );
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

  /// `users` exactly as schema v3 created it — `drift_schemas/drift_schema_v3.json`.
  /// The migration tests compare it against that dump.
  static const String _usersTableV3 =
      'CREATE TABLE "users" ("id" TEXT NOT NULL, "created_at" INTEGER NOT NULL, '
      '"updated_at" INTEGER NOT NULL, "deleted_at" INTEGER NULL, '
      '"name" TEXT NOT NULL, "role" TEXT NOT NULL, "pin_hash" TEXT NOT NULL, '
      '"pin_salt" TEXT NOT NULL, "recovery_hash" TEXT NULL, '
      '"recovery_salt" TEXT NULL, '
      '"is_active" INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1)), '
      'PRIMARY KEY(id), '
      "CHECK(role IN ('admin', 'assistant')), "
      "CHECK(role = 'admin' OR(recovery_hash IS NULL AND recovery_salt IS NULL)), "
      'CHECK((recovery_hash IS NULL)=(recovery_salt IS NULL)))';

  /// `sales` exactly as schema v3 created it —
  /// `drift_schemas/drift_schema_v3.json`. The migration tests compare it
  /// against that dump.
  static const String _salesTableV3 =
      'CREATE TABLE "sales" ("id" TEXT NOT NULL, "created_at" INTEGER NOT NULL, '
      '"updated_at" INTEGER NOT NULL, "deleted_at" INTEGER NULL, '
      '"receipt_number" INTEGER NOT NULL UNIQUE, '
      '"cash_session_id" TEXT NOT NULL REFERENCES cash_sessions(id), '
      '"occurred_at" INTEGER NOT NULL, "subtotal" INTEGER NOT NULL, '
      '"discount" INTEGER NOT NULL DEFAULT 0, "total" INTEGER NOT NULL, '
      '"customer_id" TEXT NULL REFERENCES customers(id), '
      '"issued_document" TEXT NOT NULL DEFAULT \'none\', '
      '"document_series" TEXT NULL, "document_number" TEXT NULL, '
      '"customer_id_number" TEXT NULL, '
      '"status" TEXT NOT NULL DEFAULT \'completed\', '
      '"void_reason" TEXT NULL, "voided_at" INTEGER NULL, '
      '"user_id" TEXT NOT NULL REFERENCES users(id), '
      '"voided_by_user_id" TEXT NULL REFERENCES users(id), '
      'PRIMARY KEY(id), '
      "CHECK(status IN ('completed', 'voided')), "
      "CHECK(issued_document IN ('none', 'boleta')), "
      "CHECK(status = 'completed' OR(void_reason IS NOT NULL "
      'AND voided_at IS NOT NULL AND voided_by_user_id IS NOT NULL)))';

  /// `cash_sessions` exactly as schema v3 created it —
  /// `drift_schemas/drift_schema_v3.json`. The migration tests compare it
  /// against that dump.
  static const String _cashSessionsTableV3 =
      'CREATE TABLE "cash_sessions" ("id" TEXT NOT NULL, '
      '"created_at" INTEGER NOT NULL, "updated_at" INTEGER NOT NULL, '
      '"deleted_at" INTEGER NULL, "opened_at" INTEGER NOT NULL, '
      '"opening_float" INTEGER NOT NULL, "closed_at" INTEGER NULL, '
      '"expected_amount" INTEGER NULL, "counted_amount" INTEGER NULL, '
      '"variance" INTEGER NULL, "status" TEXT NOT NULL, "notes" TEXT NULL, '
      '"consolidated_boleta_series" TEXT NULL, '
      '"consolidated_boleta_number" TEXT NULL, '
      '"consolidated_boleta_amount" INTEGER NULL, '
      '"opened_by_user_id" TEXT NOT NULL REFERENCES users(id), '
      '"closed_by_user_id" TEXT NULL REFERENCES users(id), '
      'PRIMARY KEY(id), '
      "CHECK(status IN ('open', 'closed')), "
      "CHECK(status = 'open' OR(counted_amount IS NOT NULL "
      'AND variance IS NOT NULL AND expected_amount IS NOT NULL '
      'AND closed_at IS NOT NULL AND closed_by_user_id IS NOT NULL)))';

  /// The partial unique index of INV-15, as v3 created it.
  static const String _cashSessionOpenIndexV3 =
      'CREATE UNIQUE INDEX idx_cash_session_open '
      "ON cash_sessions (status) WHERE status = 'open'";

  /// `cash_movements` exactly as schema v3 created it —
  /// `drift_schemas/drift_schema_v3.json`. The migration tests compare it
  /// against that dump.
  static const String _cashMovementsTableV3 =
      'CREATE TABLE "cash_movements" ("id" TEXT NOT NULL, '
      '"created_at" INTEGER NOT NULL, "updated_at" INTEGER NOT NULL, '
      '"deleted_at" INTEGER NULL, '
      '"cash_session_id" TEXT NOT NULL REFERENCES cash_sessions(id), '
      '"type" TEXT NOT NULL, "amount" INTEGER NOT NULL, '
      '"sale_id" TEXT NULL REFERENCES sales(id), "reason" TEXT NULL, '
      '"occurred_at" INTEGER NOT NULL, '
      '"user_id" TEXT NOT NULL REFERENCES users(id), '
      'PRIMARY KEY(id), '
      "CHECK(type IN ('sale', 'void', 'withdrawal', 'cash_deposit', "
      "'tab_payment', 'returnable_refund', 'external_withdrawal')), "
      "CHECK(type NOT IN ('withdrawal', 'cash_deposit', 'void', "
      "'external_withdrawal') OR reason IS NOT NULL))";

  /// `tab_movements` exactly as schema v8 created it —
  /// `drift_schemas/drift_schema_v8.json`. The migration tests compare it
  /// against that dump.
  static const String _tabMovementsTableV8 =
      'CREATE TABLE "tab_movements" ("id" TEXT NOT NULL, '
      '"created_at" INTEGER NOT NULL, "updated_at" INTEGER NOT NULL, '
      '"deleted_at" INTEGER NULL, '
      '"customer_id" TEXT NOT NULL REFERENCES customers(id), '
      '"type" TEXT NOT NULL, "amount" INTEGER NOT NULL CHECK(amount > 0), '
      '"sale_id" TEXT NULL REFERENCES sales(id), '
      '"occurred_at" INTEGER NOT NULL, "notes" TEXT NULL, "method" TEXT NULL, '
      '"cash_session_id" TEXT NULL REFERENCES cash_sessions(id), '
      '"user_id" TEXT NOT NULL REFERENCES users(id), '
      '"voided_at" INTEGER NULL, "void_reason" TEXT NULL, '
      '"voided_by_user_id" TEXT NULL REFERENCES users(id), '
      'PRIMARY KEY(id), '
      "CHECK(type IN ('charge', 'payment')), "
      "CHECK(method IS NULL OR method IN ('cash', 'yape', 'plin', 'card')), "
      "CHECK((type = 'payment')=(method IS NOT NULL)), "
      "CHECK((type = 'payment')=(cash_session_id IS NOT NULL)), "
      "CHECK(type = 'payment' OR sale_id IS NOT NULL OR notes IS NOT NULL), "
      'CHECK((voided_at IS NULL)=(void_reason IS NULL)), '
      'CHECK((voided_at IS NULL)=(voided_by_user_id IS NULL)))';

  /// What the v3 rebuild copies into a "who did it" column: nothing, because there
  /// is no one to name. See the step for why that is safe.
  static const Expression<String> _noUser = CustomExpression<String>('NULL');

  /// The guard on the v3 and v8 rebuilds: a table about to gain a `NOT NULL`
  /// column with no value to fill it must have no rows to fill.
  Future<void> _requireEmptyBeforeRebuild(
    TableInfo<Table, Object?> table, {
    int version = 3,
  }) async {
    final count = await customSelect(
      'SELECT COUNT(*) AS c FROM ${table.actualTableName}',
    ).getSingle();
    final rows = count.read<int>('c');
    if (rows > 0) {
      throw StateError(
        'Schema v$version cannot add "who did it" to ${table.actualTableName}: it holds '
        '$rows rows and there is no record of who created them. Nothing was '
        'changed; the backup taken before opening is intact.',
      );
    }
  }
}
