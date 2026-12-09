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
/// One schema, one `schemaVersion`, one `MigrationStrategy` for all nineteen tables.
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
  static const int latestSchemaVersion = 2;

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
    },
    beforeOpen: (details) async {
      // SQLite has foreign keys **off by default**, per connection. Without this
      // line every `references()` in the schema is documentation: a sale line
      // could point at a product that does not exist and nothing would object.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
