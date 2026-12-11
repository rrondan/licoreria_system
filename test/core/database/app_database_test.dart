import 'package:drift/drift.dart' show TableUpdate;
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/seeds/regulatory_parameters.dart';

import '../../support/test_database.dart';

/// What SQLite really created, read back from `sqlite_master`.
///
/// The point of this file is that a `CHECK` written in a table class and a `CHECK`
/// present in the database are two different claims. drift assembles the
/// `CREATE TABLE` at runtime from the column definitions, and `customConstraints`
/// interacts with that assembly in ways worth verifying once rather than assuming
/// nineteen times.
void main() {
  late AppDatabase database;

  setUp(() => database = openTestDatabase());
  tearDown(() => database.close());

  group('schema', () {
    test(
      'should create all nineteen tables at the current schema version',
      () async {
        // Arrange & Act
        final tables = await schemaObjectNames(database, 'table');

        // Assert
        expect(database.schemaVersion, AppDatabase.latestSchemaVersion);
        expect(
          tables,
          containsAll(<String>{
            'store',
            'parameters',
            'categories',
            'products',
            'packagings',
            'packaging_returnables',
            'suppliers',
            'purchases',
            'purchase_lines',
            'sales',
            'sale_lines',
            'sale_payments',
            'cash_sessions',
            'cash_movements',
            'customers',
            'tab_movements',
            'stock_movements',
            'print_queue',
            'sync_outbox',
          }),
        );
      },
    );

    test('should keep the primary key when a table also declares custom '
        'constraints', () async {
      // Arrange & Act
      // `products`, `sales`, `packagings` and six others carry row CHECKs through
      // customConstraints. If declaring those had displaced drift's own PRIMARY KEY
      // clause, the tables would still create, still accept every insert, and
      // silently allow duplicate ids — a failure that would surface months later as
      // impossible data.
      final products = await schemaSqlFor(database, 'products');
      final sales = await schemaSqlFor(database, 'sales');
      final store = await schemaSqlFor(database, 'store');

      // Assert
      expect(products, contains('PRIMARY KEY'));
      expect(sales, contains('PRIMARY KEY'));
      expect(store, contains('PRIMARY KEY'));
    });

    test('should keep foreign keys when a table also declares custom '
        'constraints', () async {
      // Arrange & Act
      final saleLines = await schemaSqlFor(database, 'sale_lines');
      final packagings = await schemaSqlFor(database, 'packagings');

      // Assert
      expect(saleLines, contains('REFERENCES sales'));
      expect(packagings, contains('REFERENCES products'));
    });
  });

  group('invariants verified by row CHECK', () {
    Future<void> expectCheck(String table, String fragment) async {
      final sql = await schemaSqlFor(database, table);
      expect(
        sql.replaceAll(RegExp(r'\s+'), ' '),
        contains(fragment),
        reason: '$table is missing the CHECK for: $fragment',
      );
    }

    test(
      'INV-06: products rejects a returnable that is also chillable',
      () async {
        await expectCheck(
          'products',
          'CHECK (NOT (is_returnable = 1 AND is_chillable = 1))',
        );
      },
    );

    test(
      'INV-09: packagings requires a price unless the type is purchase',
      () async {
        await expectCheck(
          'packagings',
          "CHECK (type = 'purchase' OR price IS NOT NULL)",
        );
      },
    );

    test(
      'INV-13: sales requires a reason and a timestamp on a voided sale',
      () async {
        await expectCheck(
          'sales',
          "CHECK (status = 'completed' OR (void_reason",
        );
      },
    );

    test('INV-16: cash_movements requires a reason on the four types that move '
        'money without a sale', () async {
      await expectCheck(
        'cash_movements',
        "CHECK (type NOT IN ('withdrawal', 'cash_deposit', 'void', "
            "'external_withdrawal') OR reason IS NOT NULL)",
      );
    });

    test('INV-17: cash_sessions requires a counted amount and a variance once '
        'closed', () async {
      await expectCheck(
        'cash_sessions',
        "CHECK (status = 'open' OR (counted_amount IS NOT NULL",
      );
    });

    test('INV-19: stock_movements requires a reason on the four types that '
        'reduce stock without a sale', () async {
      await expectCheck(
        'stock_movements',
        "CHECK (type NOT IN ('shrinkage', 'adjustment', 'own_use', "
            "'external_withdrawal') OR reason IS NOT NULL)",
      );
    });

    test('INV-20: products rejects a negative average cost', () async {
      await expectCheck('products', 'CHECK (average_cost >= 0)');
    });

    test('INV-21: stock_movements accepts a null reference_type through the '
        'IS NULL OR form', () async {
      // `x IN (NULL)` is never true in SQL. A CHECK on a nullable column passes by
      // evaluating to UNKNOWN, not because of the NULL in the list, so the explicit
      // `IS NULL OR` form is what the invariant declares and what has to be here.
      await expectCheck(
        'stock_movements',
        'CHECK (reference_type IS NULL OR reference_type IN '
            "('sale', 'purchase', 'void'))",
      );
    });
  });

  group('invariants verified by partial unique index', () {
    test('should create the five partial unique indexes the invariants '
        'declare', () async {
      // Arrange & Act
      final indexes = await schemaObjectNames(database, 'index');

      // Assert
      // INV-01, INV-03, INV-04, INV-15 and, since schemaVersion 2, INV-08's
      // second clause. Each one expresses a rule about *other rows*, which no row
      // CHECK can reach — this is exactly the mechanism 04-invariants.md says to
      // reach for before reaching for code.
      expect(
        indexes,
        containsAll(<String>{
          'idx_packaging_default',
          'idx_packaging_factor',
          'idx_packaging_barcode',
          'idx_cash_session_open',
          'idx_packaging_returnable',
        }),
      );
    });

    test('INV-15: the open-session index is unique over a constant value', () async {
      // Arrange & Act
      final sql = await schemaSqlFor(database, 'idx_cash_session_open');

      // Assert
      // The trick worth not losing in a refactor: the index is on a column whose
      // value is constant inside the subset, so uniqueness of that value forces
      // uniqueness of the whole subset — at most one open session, ever.
      expect(sql.replaceAll(RegExp(r'\s+'), ' '), contains('UNIQUE'));
      expect(
        sql.replaceAll(RegExp(r'\s+'), ' '),
        contains("WHERE status = 'open'"),
      );
    });

    test('should exclude soft-deleted rows from every catalog index', () async {
      // Arrange & Act
      final defaultIndex = await schemaSqlFor(
        database,
        'idx_packaging_default',
      );
      final factorIndex = await schemaSqlFor(database, 'idx_packaging_factor');
      final barcodeIndex = await schemaSqlFor(
        database,
        'idx_packaging_barcode',
      );
      final returnableIndex = await schemaSqlFor(
        database,
        'idx_packaging_returnable',
      );

      // Assert
      // A deleted packaging must not reserve a barcode or a factor forever, and a
      // deleted returnable link must not reserve its combination forever either.
      for (final sql in [
        defaultIndex,
        factorIndex,
        barcodeIndex,
        returnableIndex,
      ]) {
        expect(sql, contains('deleted_at IS NULL'));
      }
    });

    test('should create the lookup indexes the data model declares', () async {
      // Arrange & Act
      final indexes = await schemaObjectNames(database, 'index');

      // Assert
      expect(
        indexes,
        containsAll(<String>{
          'idx_packaging_product',
          'idx_stock_movement_product',
          'idx_stock_movement_occurred',
          'idx_stock_movement_reference',
          'idx_category_name',
        }),
      );
    });
  });

  group('watchTables', () {
    test('should give each set of tables its own trigger, so one stream does '
        'not swallow another (2026-12-10)', () async {
      // Arrange: the cash trigger subscribes first.
      var cashEmissions = 0;
      var catalogEmissions = 0;
      final cash = database
          .watchTables({database.cashSessionsTable})
          .listen((_) => cashEmissions++);
      await pumpEventQueue();
      final catalog = database
          .watchTables({database.productsTable})
          .listen((_) => catalogEmissions++);
      await pumpEventQueue();

      // Act
      database.notifyUpdates({TableUpdate.onTable(database.productsTable)});
      await pumpEventQueue();

      // Assert: the catalog heard it; the cash trigger did not.
      expect(catalogEmissions, 2);
      expect(cashEmissions, 1);
      await catalog.cancel();
      await cash.cancel();
    });
  });

  group('regulatory parameters', () {
    test('should seed the eight rows when the database is created', () async {
      // Arrange & Act
      final rows = await database.select(database.parametersTable).get();

      // Assert
      // Part of a working database rather than demo data: they do not depend on
      // --dart-define=SEED, and a factory reset preserves them.
      expect(rows, hasLength(8));
      expect(
        rows.map((row) => row.key).toSet(),
        RegulatoryParameters.all.map((p) => p.key).toSet(),
      );
    });

    test('should store the thresholds in céntimos', () async {
      // Arrange & Act
      final rows = await database.select(database.parametersTable).get();
      final byKey = {for (final row in rows) row.key: row.value};

      // Assert
      // S/ 8,000 is 800000, S/ 700 is 70000. Anything reading these as soles would
      // put the NRUS alarm off by two orders of magnitude.
      expect(byKey['monthly_threshold_cat2'], 800000);
      expect(byKey['monthly_threshold_cat1'], 500000);
      expect(byKey['annual_income_threshold'], 9600000);
      expect(byKey['annual_purchase_threshold'], 9600000);
      expect(byKey['flat_fee_cat1'], 2000);
      expect(byKey['flat_fee_cat2'], 5000);
      expect(byKey['id_number_threshold'], 70000);
      expect(byKey['document_threshold'], 500);
    });

    test('should be idempotent when applied twice, because factory reset '
        'preserves the table', () async {
      // Arrange
      final before = await database.select(database.parametersTable).get();

      // Act
      await RegulatoryParameters.apply(database, now: 1);
      final after = await database.select(database.parametersTable).get();

      // Assert
      expect(after, hasLength(before.length));
    });
  });

  group('foreign keys', () {
    test('should be enforced, not merely declared', () async {
      // Arrange & Act & Assert
      // SQLite disables foreign keys by default on every connection. Without the
      // PRAGMA in beforeOpen, every `references()` in the schema would be a
      // comment.
      final rows = await database.customSelect('PRAGMA foreign_keys').get();
      expect(rows.first.read<int>('foreign_keys'), 1);
    });
  });
}
