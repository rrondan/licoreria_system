import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/seeds/regulatory_parameters.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_session_status.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_type.dart';

import 'generated/schema.dart';

/// Migration tests — ADR-0025, step 4.
///
/// **This is the only point in the project where a mistake is irreversible and
/// destroys a real business's data, with tax implications.** The reference project
/// had no schema versioning at all, and its de facto strategy when a format changed
/// was `catch → []`: silently discard. Acceptable for a ten-item search history;
/// catastrophic for a liquor store's sales.
///
/// Every jump has two kinds of test: the shape (`migrateAndValidate` against the
/// dumped reference in `drift_schemas/`) and the data — rows written **at the older
/// version** and read back after the jump. Writing them at the older version is
/// less obvious than it looks; see [_AppDatabaseAt].
///
/// The v1 group also checks the starting point every later jump depends on: that
/// `drift_schema_v1.json` is exactly what was published. If that reference drifts
/// from reality, every migration test verifies the wrong starting point.
void main() {
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  group('schema v1', () {
    test(
      'should create v1 from scratch and match the versioned reference',
      () async {
        // Arrange
        // startAt(1) builds a database from the *dumped* schema, not from our code.
        final connection = await verifier.startAt(1);
        final database = AppDatabase(connection);

        // Act & Assert
        // migrateAndValidate opens our AppDatabase over it and compares the
        // resulting schema against the reference, column by column and index by
        // index. A CHECK added to a table class and never dumped fails here.
        await verifier.migrateAndValidate(database, 1);
        await database.close();
      },
    );

    test('should hold the data inserted at v1 after the migration runs', () async {
      // Arrange
      final schema = await verifier.schemaAt(1);
      final writer = _AppDatabaseAt(schema.newConnection(), version: 1);
      await _insertRepresentativeData(writer);
      await writer.close();
      final database = AppDatabase(schema.newConnection());

      // Act
      await verifier.migrateAndValidate(database, 1);

      // Assert
      // Point 5 of /drift-migration, and the one that matters: a test verifying
      // only the shape of the schema proves nothing about the safety of the data,
      // and the shape is precisely what drift already guarantees.
      final store = await database.select(database.storeTable).getSingle();
      final categories = await database.select(database.categoriesTable).get();
      // Raw SQL for products: the table class now describes v3, whose two extra
      // columns a v1 database does not have.
      final products = await database
          .customSelect('SELECT current_stock FROM products')
          .get();
      final packagings = await database.select(database.packagingsTable).get();
      final movements = await database
          .select(database.stockMovementsTable)
          .get();

      expect(store.tradeName, 'Licorería Demo');
      expect(store.cutoffHour, 300);
      expect(categories, hasLength(2));
      expect(
        categories.singleWhere((c) => c.id == 'cat-deleted').deletedAt,
        1_755_500_000_000,
      );
      expect(products, hasLength(1));
      expect(products.single.read<int>('current_stock'), 48);
      expect(packagings, hasLength(2));
      // The nullable columns survive as null rather than as a default.
      expect(packagings.firstWhere((p) => p.factor == 12).barcode, isNull);
      expect(movements, hasLength(1));

      await database.close();
    });
  });

  group('schema v1 → v2', () {
    test('should migrate v1 to v2 and match the versioned reference', () async {
      // Arrange
      final connection = await verifier.startAt(1);
      final database = AppDatabase(connection);

      // Act & Assert
      await verifier.migrateAndValidate(database, 2);
      await database.close();
    });

    test('should preserve packaging_returnables rows inserted at v1 after '
        'migrating to v2', () async {
      // Arrange
      final schema = await verifier.schemaAt(1);
      final writer = _AppDatabaseAt(schema.newConnection(), version: 1);
      await _insertRepresentativeData(writer);
      // A returnable product, linked to the crate packaging `_insertRepresentativeData`
      // already creates on `prod-1` — the seeded Pilsen 650ml → Jaba x12 case.
      await writer
          .into(writer.productsTable)
          .insert(
            ProductsTableCompanion.insert(
              id: const Value('prod-crate'),
              name: 'Jaba plástica x12',
              categoryId: 'cat-1',
              isReturnable: const Value(true),
              createdAt: 1,
              updatedAt: 1,
            ),
          );
      await writer
          .into(writer.packagingsTable)
          .insert(
            PackagingsTableCompanion.insert(
              id: const Value('pack-crate-deposit'),
              productId: 'prod-crate',
              name: 'Unidad',
              factor: 1,
              price: const Value(1000),
              type: PackagingType.sale,
              isDefault: const Value(true),
              createdAt: 1,
              updatedAt: 1,
            ),
          );
      await writer
          .into(writer.packagingReturnablesTable)
          .insert(
            PackagingReturnablesTableCompanion.insert(
              packagingId: 'pack-crate',
              returnableProductId: 'prod-crate',
              quantity: 1,
              createdAt: 1,
              updatedAt: 1,
            ),
          );
      await writer.close();
      final database = AppDatabase(schema.newConnection());

      // Act
      await verifier.migrateAndValidate(database, 2);

      // Assert
      final links = await database
          .select(database.packagingReturnablesTable)
          .get();
      expect(links, hasLength(1));
      expect(links.single.returnableProductId, 'prod-crate');
      await database.close();
    });

    test('INV-08: the v1 → v2 partial unique index rejects a duplicate link '
        'after migrating', () async {
      // Arrange
      final schema = await verifier.schemaAt(1);
      final writer = _AppDatabaseAt(schema.newConnection(), version: 1);
      await _insertRepresentativeData(writer);
      await writer
          .into(writer.productsTable)
          .insert(
            ProductsTableCompanion.insert(
              id: const Value('prod-crate'),
              name: 'Jaba plástica x12',
              categoryId: 'cat-1',
              isReturnable: const Value(true),
              createdAt: 1,
              updatedAt: 1,
            ),
          );
      await writer.close();
      final database = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(database, 2);
      await database
          .into(database.packagingReturnablesTable)
          .insert(
            PackagingReturnablesTableCompanion.insert(
              packagingId: 'pack-crate',
              returnableProductId: 'prod-crate',
              quantity: 1,
              createdAt: 1,
              updatedAt: 1,
            ),
          );

      // Act
      Future<void> insertDuplicateLink() => database
          .into(database.packagingReturnablesTable)
          .insert(
            PackagingReturnablesTableCompanion.insert(
              packagingId: 'pack-crate',
              returnableProductId: 'prod-crate',
              quantity: 1,
              createdAt: 1,
              updatedAt: 1,
            ),
          );

      // Assert
      // The index is created by the v1 → v2 step itself, not only by onCreate:
      // this proves the migrated database enforces it, not merely a fresh one.
      await expectLater(
        insertDuplicateLink,
        throwsA(
          isA<SqliteException>().having(
            (e) => e.extendedResultCode,
            'extendedResultCode',
            2067,
          ),
        ),
      );
      await database.close();
    });
  });

  group('schema v2 → v3', () {
    // The v2 data is written with raw SQL against the *dumped* v2 schema, not
    // through AppDatabase: the table classes now describe v3, and a fixture that
    // depends on them would be testing the migration against itself.

    test('should migrate v2 to v3 and match the versioned reference', () async {
      // Arrange
      final connection = await verifier.startAt(2);
      final database = AppDatabase(connection);

      // Act & Assert
      await verifier.migrateAndValidate(database, 3);
      await database.close();
    });

    test('should preserve every catalog, supplier and customer row inserted at '
        'v2 after migrating to v3', () async {
      // Arrange
      final schema = await verifier.schemaAt(2);
      _insertV2Data((execute: schema.rawDatabase.execute));
      final database = AppDatabase(schema.newConnection());

      // Act
      await verifier.migrateAndValidate(database, 3);

      // Assert
      // Point 5 of /drift-migration. Every row inserted at v2 is read back
      // through the v3 table classes, field by field where it matters.
      final store = await database.select(database.storeTable).getSingle();
      expect(store.tradeName, 'Licorería Demo');

      final categories = await database.select(database.categoriesTable).get();
      expect(categories, hasLength(2));
      expect(
        categories.singleWhere((c) => c.id == 'cat-deleted').deletedAt,
        1_755_500_000_000,
      );

      final products = await database.select(database.productsTable).get();
      expect(products, hasLength(2));
      final beer = products.singleWhere((p) => p.id == 'prod-1');
      expect(beer.name, 'Cerveza Pilsen 650ml retornable');
      expect(beer.currentStock, -3);
      expect(beer.reorderLevel, 12);
      expect(beer.averageCost, 310);
      expect(beer.isChillable, isTrue);
      final crate = products.singleWhere((p) => p.id == 'prod-crate');
      expect(crate.isReturnable, isTrue);
      expect(crate.isActive, isFalse);
      // The two new columns: products that predate users have no creator and
      // are not waiting for review.
      for (final product in products) {
        expect(product.pendingReview, isFalse);
        expect(product.createdByUserId, isNull);
      }

      final packagings = await database.select(database.packagingsTable).get();
      expect(packagings, hasLength(3));
      expect(
        packagings.singleWhere((p) => p.id == 'pack-unit').barcode,
        '7501234567890',
      );
      expect(
        packagings.singleWhere((p) => p.id == 'pack-crate').barcode,
        isNull,
      );

      final links = await database
          .select(database.packagingReturnablesTable)
          .get();
      expect(links.single.returnableProductId, 'prod-crate');

      final movements = await database
          .select(database.stockMovementsTable)
          .get();
      expect(movements.map((m) => m.baseQuantity), unorderedEquals([48, -51]));

      final supplier = await database
          .select(database.suppliersTable)
          .getSingle();
      expect(supplier.ruc, isNull);
      final customer = await database
          .select(database.customersTable)
          .getSingle();
      expect(customer.tabBalance, 1500);

      // The tables v3 adds or rebuilds start empty, and nothing dangles.
      expect(await database.select(database.usersTable).get(), isEmpty);
      expect(await database.select(database.salesTable).get(), isEmpty);
      final dangling = await database
          .customSelect('PRAGMA foreign_key_check')
          .get();
      expect(dangling, isEmpty);
      await database.close();
    });

    test('should refuse to migrate, and leave v2 intact, when a rebuilt table '
        'already holds a sale', () async {
      // Arrange
      // The case v3 was designed never to meet: a sale with its lines and its
      // payments, made before anyone could sign in. It has no author, and the
      // step must not invent one.
      final schema = await verifier.schemaAt(2);
      _insertV2Data((execute: schema.rawDatabase.execute));
      _insertV2Sale((execute: schema.rawDatabase.execute));
      final database = AppDatabase(schema.newConnection());

      // Act
      Future<void> migrate() => verifier.migrateAndValidate(database, 3);

      // Assert
      await expectLater(
        migrate,
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('sales'),
          ),
        ),
      );
      // Rolled back as a whole: still v2, no users table, the sale untouched.
      final raw = schema.rawDatabase;
      expect(raw.select('PRAGMA user_version').single.values.single, 2);
      expect(
        raw.select(
          "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'users'",
        ),
        isEmpty,
      );
      expect(raw.select('SELECT total FROM sales').single['total'], 8700);
      expect(raw.select('SELECT * FROM sale_lines'), hasLength(1));
      expect(raw.select('SELECT * FROM sale_payments'), hasLength(1));
      expect(
        raw.select("PRAGMA table_info('products')").map((c) => c['name']),
        isNot(contains('pending_review')),
      );
      await database.close();
    });

    test('INV-15 survives the rebuild: a second open session is still rejected '
        'after migrating', () async {
      // Arrange
      final schema = await verifier.schemaAt(2);
      final database = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(database, 3);
      await _insertUserRow(database);
      await _insertOpenSession(database, 'sess-1');

      // Act
      Future<void> openAnother() => _insertOpenSession(database, 'sess-2');

      // Assert
      // `idx_cash_session_open` belongs to the table drift drops and recreates.
      // alterTable re-creates indexes from sqlite_master; this proves it did.
      await expectLater(
        openAnother,
        throwsA(
          isA<SqliteException>().having(
            (e) => e.extendedResultCode,
            'extendedResultCode',
            2067,
          ),
        ),
      );
      await database.close();
    });

    test('INV-13 after migrating: a voided sale without who voided it is '
        'rejected', () async {
      // Arrange
      final schema = await verifier.schemaAt(2);
      final database = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(database, 3);
      await _insertUserRow(database);
      await _insertOpenSession(database, 'sess-1');

      // Act
      Future<void> insertVoidedSale() => database
          .into(database.salesTable)
          .insert(
            SalesTableCompanion.insert(
              receiptNumber: 1,
              cashSessionId: 'sess-1',
              occurredAt: 1,
              subtotal: 400,
              total: 400,
              userId: 'user-1',
              status: const Value('voided'),
              voidReason: const Value('Cliente se arrepintió'),
              voidedAt: const Value(2),
              createdAt: 1,
              updatedAt: 1,
            ),
          );

      // Assert
      await expectLater(
        insertVoidedSale,
        throwsA(
          isA<SqliteException>().having(
            (e) => e.extendedResultCode,
            'extendedResultCode',
            275, // SQLITE_CONSTRAINT_CHECK
          ),
        ),
      );
      await database.close();
    });

    // PR #5 review S12: the refusal was tested only with `sales` filled. Each
    // table the step rebuilds gets its own case. The raw connection has foreign
    // keys off, so each row can be the only one in the database, and the
    // message names the table that held it rather than the first one checked.
    for (final (table, rows) in const [
      (
        'cash_sessions',
        [
          'INSERT INTO cash_sessions (id, created_at, updated_at, opened_at, '
              "opening_float, status) VALUES ('sess-1', 1, 1, 1, 10000, 'open')",
        ],
      ),
      (
        'cash_movements',
        [
          'INSERT INTO cash_movements (id, created_at, updated_at, '
              'cash_session_id, type, amount, reason, occurred_at) VALUES '
              "('cm-1', 1, 1, 'sess-gone', 'cash_deposit', 2000, 'Sencillo', 1)",
        ],
      ),
      (
        'purchases',
        [
          'INSERT INTO purchases (id, created_at, updated_at, occurred_at, '
              "total) VALUES ('pur-1', 1, 1, 1, 12000)",
        ],
      ),
    ]) {
      test('should refuse to migrate, and leave v2 intact, when $table '
          'already holds a row', () async {
        // Arrange
        final schema = await verifier.schemaAt(2);
        rows.forEach(schema.rawDatabase.execute);
        final database = AppDatabase(schema.newConnection());

        // Act
        Future<void> migrate() => verifier.migrateAndValidate(database, 3);

        // Assert
        await expectLater(
          migrate,
          throwsA(
            isA<StateError>().having(
              (e) => e.message,
              'message',
              contains(table),
            ),
          ),
        );
        final raw = schema.rawDatabase;
        expect(raw.select('PRAGMA user_version').single.values.single, 2);
        expect(raw.select('SELECT * FROM $table'), hasLength(1));
        await database.close();
      });
    }
  });

  group('schema v3 → v4', () {
    // Written with raw SQL against the dumped v3 schema, for the same reason as
    // the v2 fixtures: the table classes now describe v4.

    test('should migrate v3 to v4 and match the versioned reference', () async {
      // Arrange
      final connection = await verifier.startAt(3);
      final database = AppDatabase(connection);

      // Act & Assert
      await verifier.migrateAndValidate(database, 4);
      await database.close();
    });

    test('should keep every user and what they recorded, and start them with '
        'no failed PINs and no wait (BR-117)', () async {
      // Arrange
      final schema = await verifier.schemaAt(3);
      final raw = (execute: schema.rawDatabase.execute);
      _insertV2Data(raw);
      _insertV3UsersAndSale(raw);
      final database = AppDatabase(schema.newConnection());

      // Act
      await verifier.migrateAndValidate(database, 4);

      // Assert
      final users = await database.select(database.usersTable).get();
      expect(users, hasLength(2));
      final admin = users.singleWhere((u) => u.id == 'user-admin');
      expect(admin.name, 'Dueña Demo');
      expect(admin.pinHash, r'pbkdf2-sha256$1$cGlu');
      expect(admin.recoveryHash, r'pbkdf2-sha256$1$cmVj');
      final assistant = users.singleWhere((u) => u.id == 'user-assistant');
      expect(assistant.isActive, isFalse);
      expect(assistant.recoveryHash, isNull);
      for (final user in users) {
        expect(user.failedPinAttempts, 0);
        expect(user.pinLockedUntil, isNull);
      }

      final session = await database
          .select(database.cashSessionsTable)
          .getSingle();
      expect(session.openedByUserId, 'user-admin');
      final sale = await database.select(database.salesTable).getSingle();
      expect(sale.userId, 'user-assistant');
      expect(sale.total, 8700);
      expect(
        await database.select(database.saleLinesTable).get(),
        hasLength(1),
      );
      expect(
        await database.select(database.salePaymentsTable).get(),
        hasLength(1),
      );
      final product = (await database.select(database.productsTable).get())
          .singleWhere((p) => p.id == 'prod-1');
      expect(product.pendingReview, isTrue);
      expect(product.createdByUserId, 'user-assistant');
      expect(
        await database.customSelect('PRAGMA foreign_key_check').get(),
        isEmpty,
      );
      await database.close();
    });
  });

  group('schema v4 → v5', () {
    // D10, 2026-12-10: an index and nothing else. Written with raw SQL against
    // the dumped v4 schema, like the jumps before it.

    test('should migrate v4 to v5 and match the versioned reference', () async {
      // Arrange
      final connection = await verifier.startAt(4);
      final database = AppDatabase(connection);

      // Act & Assert
      await verifier.migrateAndValidate(database, 5);
      await database.close();
    });

    test('should keep every session, movement and sale, and add the index on '
        'cash_movements.cash_session_id (D10)', () async {
      // Arrange
      final schema = await verifier.schemaAt(4);
      final raw = (execute: schema.rawDatabase.execute);
      _insertV2Data(raw);
      _insertV3UsersAndSale(raw);
      raw.execute(
        'INSERT INTO cash_movements (id, created_at, updated_at, '
        'cash_session_id, type, amount, sale_id, occurred_at, user_id) VALUES '
        "('cm-1', 1, 1, 'sess-1', 'sale', 8700, 'sale-1', 1, 'user-assistant')",
      );
      raw.execute(
        'INSERT INTO cash_movements (id, created_at, updated_at, '
        'cash_session_id, type, amount, reason, occurred_at, user_id) VALUES '
        "('cm-2', 1, 1, 'sess-1', 'withdrawal', -2000, 'Proveedor', 2, "
        "'user-admin')",
      );
      final database = AppDatabase(schema.newConnection());

      // Act
      await verifier.migrateAndValidate(database, 5);

      // Assert
      final movements = await (database.select(
        database.cashMovementsTable,
      )..orderBy([(m) => OrderingTerm(expression: m.occurredAt)])).get();
      expect(movements.map((m) => m.id), ['cm-1', 'cm-2']);
      expect(movements.first.saleId, 'sale-1');
      expect(movements.last.amount, -2000);
      expect(movements.last.reason, 'Proveedor');
      final sale = await database.select(database.salesTable).getSingle();
      expect(sale.total, 8700);
      expect(
        await database.select(database.saleLinesTable).get(),
        hasLength(1),
      );
      final index = await database
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'index' "
            "AND tbl_name = 'cash_movements'",
          )
          .get();
      expect(
        index.map((row) => row.read<String>('name')),
        contains('idx_cash_movement_session'),
      );
      expect(
        await database.customSelect('PRAGMA foreign_key_check').get(),
        isEmpty,
      );
      await database.close();
    });
  });

  group('schema v5 → v6', () {
    // The PR #11 review, 2026-12-11: three indexes and nothing else, for the
    // sales list and the void.

    test('should migrate v5 to v6 and match the versioned reference', () async {
      // Arrange
      final connection = await verifier.startAt(5);
      final database = AppDatabase(connection);

      // Act & Assert
      await verifier.migrateAndValidate(database, 6);
      await database.close();
    });

    test('should keep every sale, line, payment and movement, and add the '
        'indexes the sales list reads by', () async {
      // Arrange
      final schema = await verifier.schemaAt(5);
      final raw = (execute: schema.rawDatabase.execute);
      _insertV2Data(raw);
      _insertV3UsersAndSale(raw);
      raw.execute(
        'INSERT INTO sale_payments (id, created_at, updated_at, sale_id, '
        "method, amount) VALUES ('sp-2', 1, 1, 'sale-1', 'yape', 0)",
      );
      raw.execute(
        'INSERT INTO cash_movements (id, created_at, updated_at, '
        'cash_session_id, type, amount, sale_id, occurred_at, user_id) VALUES '
        "('cm-1', 1, 1, 'sess-1', 'sale', 8700, 'sale-1', 1, 'user-assistant')",
      );
      raw.execute(
        "UPDATE sales SET status = 'voided', void_reason = 'Cobro duplicado', "
        "voided_at = 2, voided_by_user_id = 'user-admin' WHERE id = 'sale-1'",
      );
      final database = AppDatabase(schema.newConnection());

      // Act
      await verifier.migrateAndValidate(database, 6);

      // Assert
      final sale = await database.select(database.salesTable).getSingle();
      expect(sale.total, 8700);
      expect(sale.voidReason, 'Cobro duplicado');
      expect(sale.voidedByUserId, 'user-admin');
      final line = await database.select(database.saleLinesTable).getSingle();
      expect(line.productName, 'Cerveza Pilsen 650ml retornable');
      expect(line.subtotal, 8700);
      final payments = await (database.select(
        database.salePaymentsTable,
      )..orderBy([(p) => OrderingTerm(expression: p.id)])).get();
      expect(payments.map((p) => p.method), ['cash', 'yape']);
      expect(
        (await database.select(database.cashMovementsTable).getSingle()).saleId,
        'sale-1',
      );
      final indexes = await database
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'index' "
            "AND tbl_name IN ('sales', 'sale_lines', 'sale_payments')",
          )
          .get();
      expect(
        indexes.map((row) => row.read<String>('name')),
        containsAll([
          'idx_sale_session',
          'idx_sale_line_sale',
          'idx_sale_payment_sale',
        ]),
      );
      expect(
        await database.customSelect('PRAGMA foreign_key_check').get(),
        isEmpty,
      );
      await database.close();
    });
  });

  group('schema v6 → v7', () {
    // Audit of PR #16, S3: a close keeps the document threshold it was made
    // with. One nullable column, backfilled only where a consolidated Boleta
    // was recorded.

    test('should migrate v6 to v7 and match the versioned reference', () async {
      // Arrange
      final connection = await verifier.startAt(6);
      final database = AppDatabase(connection);

      // Act & Assert
      await verifier.migrateAndValidate(database, 7);
      await database.close();
    });

    test('should keep every session and sale, give the closes that carry a '
        'Boleta the threshold in force, and leave the others null', () async {
      // Arrange
      final schema = await verifier.schemaAt(6);
      final raw = (execute: schema.rawDatabase.execute);
      _insertV2Data(raw);
      _insertV3UsersAndSale(raw);
      for (final sql in const [
        // A threshold of S/ 8, not the seeded S/ 5: the backfill must read the
        // parameter, not a literal.
        'INSERT INTO parameters (key, value, description, created_at, '
            "updated_at) VALUES ('document_threshold', 800, 'x', 1, 1)",
        // Closed, with its consolidated Boleta.
        'INSERT INTO cash_sessions (id, created_at, updated_at, opened_at, '
            'opening_float, closed_at, expected_amount, counted_amount, '
            'variance, status, consolidated_boleta_series, '
            'consolidated_boleta_number, consolidated_boleta_amount, '
            'opened_by_user_id, closed_by_user_id) VALUES '
            "('sess-boleta', 1, 1, 1, 5000, 2, 5000, 5000, 0, 'closed', "
            "'B001', '000051', 300, 'user-admin', 'user-admin')",
        // Closed, no Boleta, with an amount: a day she left undocumented.
        'INSERT INTO cash_sessions (id, created_at, updated_at, opened_at, '
            'opening_float, closed_at, expected_amount, counted_amount, '
            'variance, status, consolidated_boleta_amount, '
            'opened_by_user_id, closed_by_user_id) VALUES '
            "('sess-amount', 1, 1, 1, 5000, 2, 5000, 4800, -200, 'closed', "
            "300, 'user-admin', 'user-admin')",
        // Closed, nothing to consolidate.
        'INSERT INTO cash_sessions (id, created_at, updated_at, opened_at, '
            'opening_float, closed_at, expected_amount, counted_amount, '
            'variance, status, opened_by_user_id, closed_by_user_id) VALUES '
            "('sess-plain', 1, 1, 1, 5000, 2, 5000, 5000, 0, 'closed', "
            "'user-admin', 'user-admin')",
      ]) {
        raw.execute(sql);
      }
      final database = AppDatabase(schema.newConnection());

      // Act
      await verifier.migrateAndValidate(database, 7);

      // Assert
      final sessions = {
        for (final s in await database.select(database.cashSessionsTable).get())
          s.id: s,
      };
      expect(sessions, hasLength(4));
      expect(sessions['sess-boleta']!.consolidatedBoletaThreshold, 800);
      expect(sessions['sess-boleta']!.consolidatedBoletaSeries, 'B001');
      expect(sessions['sess-boleta']!.consolidatedBoletaNumber, '000051');
      expect(sessions['sess-boleta']!.consolidatedBoletaAmount, 300);
      expect(sessions['sess-boleta']!.countedAmount, 5000);
      expect(sessions['sess-amount']!.consolidatedBoletaThreshold, isNull);
      expect(sessions['sess-amount']!.consolidatedBoletaAmount, 300);
      expect(sessions['sess-amount']!.variance, -200);
      expect(sessions['sess-plain']!.consolidatedBoletaThreshold, isNull);
      // The session still open is untouched.
      expect(sessions['sess-1']!.consolidatedBoletaThreshold, isNull);
      expect(sessions['sess-1']!.openingFloat, 10000);
      final sale = await database.select(database.salesTable).getSingle();
      expect(sale.total, 8700);
      final line = await database.select(database.saleLinesTable).getSingle();
      expect(line.subtotal, 8700);
      final payment = await database
          .select(database.salePaymentsTable)
          .getSingle();
      expect(payment.amount, 8700);
      expect(
        await database.customSelect('PRAGMA foreign_key_check').get(),
        isEmpty,
      );
      await database.close();
    });

    test('should keep every sale, and take the last write of one with a '
        'Boleta as the moment it was recorded', () async {
      // Arrange
      final schema = await verifier.schemaAt(6);
      final raw = (execute: schema.rawDatabase.execute);
      _insertV2Data(raw);
      _insertV3UsersAndSale(raw);
      raw.execute(
        'INSERT INTO sales (id, created_at, updated_at, receipt_number, '
        'cash_session_id, occurred_at, subtotal, total, user_id, '
        'issued_document, document_series, document_number, '
        "customer_id_number) VALUES ('sale-boleta', 1, 900, 2, 'sess-1', 2, "
        "3200, 3200, 'user-admin', 'boleta', '001', '000046', '01234567')",
      );
      raw.execute(
        'INSERT INTO sale_payments (id, created_at, updated_at, sale_id, '
        "method, amount) VALUES ('sp-2', 1, 1, 'sale-boleta', 'yape', 3200)",
      );
      final database = AppDatabase(schema.newConnection());

      // Act
      await verifier.migrateAndValidate(database, 7);

      // Assert
      final sales = {
        for (final s in await database.select(database.salesTable).get())
          s.id: s,
      };
      expect(sales, hasLength(2));
      expect(sales['sale-boleta']!.boletaRecordedAt, 900);
      expect(sales['sale-boleta']!.documentSeries, '001');
      expect(sales['sale-boleta']!.documentNumber, '000046');
      expect(sales['sale-boleta']!.customerIdNumber, '01234567');
      expect(sales['sale-boleta']!.total, 3200);
      expect(sales['sale-1']!.boletaRecordedAt, isNull);
      expect(sales['sale-1']!.total, 8700);
      await database.close();
    });
  });

  group('schema v7 → v8', () {
    // The tab (F9), 2026-12-12: `tab_movements` is rebuilt, empty until now,
    // and `cash_movements` gains a nullable link to it.

    test('should migrate v7 to v8 and match the versioned reference', () async {
      // Arrange
      final connection = await verifier.startAt(7);
      final database = AppDatabase(connection);

      // Act & Assert
      await verifier.migrateAndValidate(database, 8);
      await database.close();
    });

    test('should keep every customer, sale, payment and cash movement, and '
        'leave a tab that can be written', () async {
      // Arrange
      final schema = await verifier.schemaAt(7);
      final raw = (execute: schema.rawDatabase.execute);
      _insertV2Data(raw);
      _insertV3UsersAndSale(raw);
      for (final sql in const [
        'INSERT INTO cash_movements (id, created_at, updated_at, '
            'cash_session_id, type, amount, sale_id, occurred_at, user_id) '
            "VALUES ('cm-1', 1, 1, 'sess-1', 'sale', 8700, 'sale-1', 1, "
            "'user-assistant')",
        'INSERT INTO cash_movements (id, created_at, updated_at, deleted_at, '
            'cash_session_id, type, amount, reason, occurred_at, user_id) '
            "VALUES ('cm-2', 1, 1, 9, 'sess-1', 'withdrawal', -2000, "
            "'Proveedor', 2, 'user-admin')",
      ]) {
        raw.execute(sql);
      }
      final customersBefore = schema.rawDatabase
          .select('SELECT * FROM customers ORDER BY id')
          .map((row) => row.values.toList())
          .toList();
      expect(customersBefore, isNotEmpty);
      final database = AppDatabase(schema.newConnection());

      // Act
      await verifier.migrateAndValidate(database, 8);

      // Assert
      expect(
        schema.rawDatabase
            .select('SELECT * FROM customers ORDER BY id')
            .map((row) => row.values.toList())
            .toList(),
        customersBefore,
      );
      final movements = await (database.select(
        database.cashMovementsTable,
      )..orderBy([(m) => OrderingTerm(expression: m.id)])).get();
      expect(movements.map((m) => (m.id, m.amount, m.reason, m.deletedAt)), [
        ('cm-1', 8700, null, null),
        ('cm-2', -2000, 'Proveedor', 9),
      ]);
      expect(movements.map((m) => m.tabMovementId), everyElement(isNull));
      final sale = await database.select(database.salesTable).getSingle();
      expect(sale.total, 8700);
      final payment = await database
          .select(database.salePaymentsTable)
          .getSingle();
      expect(payment.amount, 8700);

      // A payment, and the cash movement it makes.
      final customer = customersBefore.first.first! as String;
      await database.customStatement('PRAGMA foreign_keys = ON');
      await database.customStatement(
        'INSERT INTO tab_movements (id, created_at, updated_at, customer_id, '
        'type, amount, occurred_at, method, cash_session_id, user_id) VALUES '
        "('tm-1', 1, 1, '$customer', 'payment', 500, 1, 'cash', 'sess-1', "
        "'user-admin')",
      );
      await database.customStatement(
        "UPDATE cash_movements SET tab_movement_id = 'tm-1' WHERE id = 'cm-2'",
      );
      expect(
        await database.customSelect('PRAGMA foreign_key_check').get(),
        isEmpty,
      );
      await database.close();
    });

    test('should refuse to migrate, and leave v7 intact, when the tab already '
        'holds a movement with no author', () async {
      // Arrange
      final schema = await verifier.schemaAt(7);
      final raw = (execute: schema.rawDatabase.execute);
      _insertV2Data(raw);
      _insertV3UsersAndSale(raw);
      raw.execute(
        'INSERT INTO tab_movements (id, created_at, updated_at, customer_id, '
        'type, amount, occurred_at) SELECT '
        "'tm-1', 1, 1, id, 'charge', 4500, 1 FROM customers LIMIT 1",
      );
      final database = AppDatabase(schema.newConnection());

      // Act
      Future<void> migrate() => verifier.migrateAndValidate(database, 8);

      // Assert
      await expectLater(
        migrate,
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            allOf(contains('Schema v8'), contains('tab_movements')),
          ),
        ),
      );
      final rawDb = schema.rawDatabase;
      expect(rawDb.select('PRAGMA user_version').single.values.single, 7);
      expect(
        rawDb.select('SELECT amount FROM tab_movements').single['amount'],
        4500,
      );
      expect(
        rawDb
            .select("PRAGMA table_info('cash_movements')")
            .map((c) => c['name']),
        isNot(contains('tab_movement_id')),
      );
      await database.close();
    });
  });

  group('schema v1 → v8, chained', () {
    // PR #5 review S13: every jump was tested alone. A store PC still at v1
    // takes all seven in one launch, and a step that only works on a database
    // created at its own starting version would pass every single-jump test.

    test(
      'should migrate v1 to v8 in one open and match the reference',
      () async {
        // Arrange
        final connection = await verifier.startAt(1);
        final database = AppDatabase(connection);

        // Act & Assert
        await verifier.migrateAndValidate(database, 8);
        await database.close();
      },
    );

    test(
      'should keep the data inserted at v1 through all seven jumps',
      () async {
        // Arrange
        final schema = await verifier.schemaAt(1);
        final writer = _AppDatabaseAt(schema.newConnection(), version: 1);
        await _insertRepresentativeData(writer);
        await writer.close();
        final database = AppDatabase(schema.newConnection());

        // Act
        await verifier.migrateAndValidate(database, 8);

        // Assert
        final store = await database.select(database.storeTable).getSingle();
        expect(store.tradeName, 'Licorería Demo');
        expect(store.cutoffHour, 300);
        final products = await database.select(database.productsTable).get();
        expect(products.single.currentStock, 48);
        expect(products.single.pendingReview, isFalse);
        expect(products.single.createdByUserId, isNull);
        final packagings = await database
            .select(database.packagingsTable)
            .get();
        expect(packagings, hasLength(2));
        expect(packagings.firstWhere((p) => p.factor == 12).barcode, isNull);
        expect(
          await database.select(database.stockMovementsTable).get(),
          hasLength(1),
        );
        expect(await database.select(database.usersTable).get(), isEmpty);
        expect(
          await database.customSelect('PRAGMA foreign_key_check').get(),
          isEmpty,
        );
        await database.close();
      },
    );
  });

  group('the code the app runs', () {
    test('should declare a schema version matching the newest dump', () async {
      // Arrange
      final database = AppDatabase(NativeDatabase.memory());

      // Act
      final declared = database.schemaVersion;

      // Assert
      // The tripwire for the most common way this discipline decays: bumping
      // `schemaVersion` and forgetting step 3, or dumping and forgetting the bump.
      expect(declared, GeneratedHelper.versions.last);
      expect(declared, AppDatabase.latestSchemaVersion);
      await database.close();
    });

    test('should seed the eight regulatory rows through its own onCreate', () async {
      // Arrange
      final database = AppDatabase(NativeDatabase.memory());

      // Act
      final parameters = await database.select(database.parametersTable).get();

      // Assert
      // startAt(1) above builds from the dumped schema and therefore skips our
      // onCreate. This covers the other path: a database the app itself created.
      expect(parameters, hasLength(RegulatoryParameters.all.length));
      await database.close();
    });
  });
}

/// The fixture every future migration test starts from.
///
/// Deliberately not three tidy rows: nulls where they are allowed, a soft-deleted
/// timestamp, a negative-signed movement, and the `store` row — the shapes a
/// migration is most likely to mishandle.
Future<void> _insertRepresentativeData(AppDatabase database) async {
  await database
      .into(database.storeTable)
      .insert(
        StoreTableCompanion.insert(
          id: const Value('store'),
          tradeName: 'Licorería Demo',
          ruc: '00000000000',
          address: 'Av. Ficticia 123, Cusco',
          phone: const Value('999999999'),
          nrusCategory: '2',
          receiptFooter: const Value('Documento sin valor tributario'),
          createdAt: 1,
          updatedAt: 1,
        ),
      );

  await database.batch((batch) {
    batch.insertAll(database.categoriesTable, [
      CategoriesTableCompanion.insert(
        id: const Value('cat-1'),
        name: 'Cerveza',
        createdAt: 1,
        updatedAt: 1,
      ),
      // A soft-deleted row. It has to survive a migration like any other: the
      // partial unique indexes are defined in terms of `deleted_at IS NULL`, so a
      // migration that dropped or defaulted this column would quietly change what
      // "unique" means.
      CategoriesTableCompanion.insert(
        id: const Value('cat-deleted'),
        name: 'Categoría borrada',
        createdAt: 1,
        updatedAt: 1,
        deletedAt: const Value(1_755_500_000_000),
      ),
    ]);
  });

  await database
      .into(database.productsTable)
      .insert(
        ProductsTableCompanion.insert(
          id: const Value('prod-1'),
          name: 'Cerveza Pilsen 650ml retornable',
          categoryId: 'cat-1',
          currentStock: const Value(48),
          reorderLevel: const Value(12),
          averageCost: const Value(310),
          isChillable: const Value(true),
          createdAt: 1,
          updatedAt: 1,
        ),
      );

  await database.batch((batch) {
    batch.insertAll(database.packagingsTable, [
      PackagingsTableCompanion.insert(
        id: const Value('pack-unit'),
        productId: 'prod-1',
        name: 'Unidad',
        factor: 1,
        barcode: const Value('7501234567890'),
        price: const Value(400),
        chilledSurcharge: const Value(100),
        type: PackagingType.both,
        isDefault: const Value(true),
        createdAt: 1,
        updatedAt: 1,
      ),
      PackagingsTableCompanion.insert(
        id: const Value('pack-crate'),
        productId: 'prod-1',
        name: 'Jaba x12',
        factor: 12,
        // No barcode, which is the common case for a shrink-wrapped pack.
        price: const Value(4500),
        chilledSurcharge: const Value(500),
        type: PackagingType.sale,
        createdAt: 1,
        updatedAt: 1,
      ),
    ]);
  });

  await database
      .into(database.stockMovementsTable)
      .insert(
        StockMovementsTableCompanion.insert(
          id: const Value('sm-1'),
          productId: 'prod-1',
          type: 'opening_stock',
          baseQuantity: 48,
          occurredAt: 1,
          createdAt: 1,
          updatedAt: 1,
        ),
      );
}

/// The v2 fixture for the v2 → v3 jump, in raw SQL against the dumped v2 schema.
///
/// What a real v2 database holds: the store, the catalog (a soft-deleted category,
/// an inactive returnable, a packaging without a barcode, a returnable link),
/// stock gone negative, a supplier with nulls and a customer with a tab balance.
/// No sales, cash or purchases — at v2 nothing writes them.
///
/// Takes an `execute` record rather than the database so that this file does not import
/// `sqlite3` directly; it is drift's transitive dependency, not ours.
void _insertV2Data(_RawDatabase raw) {
  for (final sql in const [
    'INSERT INTO store (id, created_at, updated_at, trade_name, ruc, address, '
        "phone, nrus_category, receipt_footer) VALUES ('store', 1, 1, "
        "'Licorería Demo', '00000000000', 'Av. Ficticia 123, Cusco', NULL, '2', "
        "'Documento sin valor tributario')",
    'INSERT INTO categories (id, created_at, updated_at, name) '
        "VALUES ('cat-1', 1, 1, 'Cerveza')",
    'INSERT INTO categories (id, created_at, updated_at, deleted_at, name) '
        "VALUES ('cat-deleted', 1, 1, 1755500000000, 'Categoría borrada')",
    'INSERT INTO products (id, created_at, updated_at, name, category_id, '
        'current_stock, reorder_level, average_cost, is_chillable) VALUES '
        "('prod-1', 1, 1, 'Cerveza Pilsen 650ml retornable', 'cat-1', -3, 12, "
        '310, 1)',
    'INSERT INTO products (id, created_at, updated_at, name, category_id, '
        "is_returnable, is_active) VALUES ('prod-crate', 1, 1, "
        "'Jaba plástica x12', 'cat-1', 1, 0)",
    'INSERT INTO packagings (id, created_at, updated_at, product_id, name, '
        'factor, barcode, price, chilled_surcharge, type, is_default) VALUES '
        "('pack-unit', 1, 1, 'prod-1', 'Unidad', 1, '7501234567890', 400, 100, "
        "'both', 1)",
    'INSERT INTO packagings (id, created_at, updated_at, product_id, name, '
        "factor, price, chilled_surcharge, type) VALUES ('pack-crate', 1, 1, "
        "'prod-1', 'Jaba x12', 12, 4500, 500, 'sale')",
    'INSERT INTO packagings (id, created_at, updated_at, product_id, name, '
        "factor, price, type, is_default) VALUES ('pack-crate-deposit', 1, 1, "
        "'prod-crate', 'Unidad', 1, 1000, 'sale', 1)",
    'INSERT INTO packaging_returnables (id, created_at, updated_at, '
        "packaging_id, returnable_product_id, quantity) VALUES ('link-1', 1, 1, "
        "'pack-crate', 'prod-crate', 1)",
    'INSERT INTO stock_movements (id, created_at, updated_at, product_id, type, '
        "base_quantity, occurred_at) VALUES ('sm-1', 1, 1, 'prod-1', "
        "'opening_stock', 48, 1)",
    'INSERT INTO stock_movements (id, created_at, updated_at, product_id, type, '
        "base_quantity, reason, occurred_at) VALUES ('sm-2', 2, 2, 'prod-1', "
        "'shrinkage', -51, 'Conteo físico', 2)",
    'INSERT INTO suppliers (id, created_at, updated_at, name) VALUES '
        "('sup-1', 1, 1, 'Distribuidora Demo SAC')",
    'INSERT INTO customers (id, created_at, updated_at, name, tab_enabled, '
        "credit_limit, tab_balance) VALUES ('cust-1', 1, 1, 'Cliente Uno', 1, "
        '20000, 1500)',
  ]) {
    raw.execute(sql);
  }
}

/// A sale at v2 with its session, line and payment — the case v3 refuses.
void _insertV2Sale(_RawDatabase raw) {
  for (final sql in const [
    'INSERT INTO cash_sessions (id, created_at, updated_at, opened_at, '
        "opening_float, status) VALUES ('sess-1', 1, 1, 1, 10000, 'open')",
    'INSERT INTO sales (id, created_at, updated_at, receipt_number, '
        "cash_session_id, occurred_at, subtotal, total) VALUES ('sale-1', 1, 1, "
        "1, 'sess-1', 1, 8700, 8700)",
    'INSERT INTO sale_lines (id, created_at, updated_at, sale_id, product_id, '
        'packaging_id, product_name, packaging_name, factor, packaging_quantity, '
        "base_quantity, unit_price, subtotal, base_unit_cost) VALUES ('sl-1', 1, "
        "1, 'sale-1', 'prod-1', 'pack-crate', 'Cerveza Pilsen 650ml retornable', "
        "'Jaba x12', 12, 1, 12, 4500, 8700, 310)",
    'INSERT INTO sale_payments (id, created_at, updated_at, sale_id, method, '
        "amount) VALUES ('sp-1', 1, 1, 'sale-1', 'cash', 8700)",
  ]) {
    raw.execute(sql);
  }
}

/// At v3, on top of [_insertV2Data]: an administrator, an inactive assistant,
/// a session she opened, a sale he made, and the beer marked as his pending
/// product — every "who did it" column v3 added, filled.
void _insertV3UsersAndSale(_RawDatabase raw) {
  for (final sql in const [
    'INSERT INTO users (id, created_at, updated_at, name, role, pin_hash, '
        'pin_salt, recovery_hash, recovery_salt) VALUES (\'user-admin\', 1, 1, '
        r"'Dueña Demo', 'admin', 'pbkdf2-sha256$1$cGlu', 'c2FsdA==', "
        r"'pbkdf2-sha256$1$cmVj', 'c2FsdA==')",
    'INSERT INTO users (id, created_at, updated_at, name, role, pin_hash, '
        "pin_salt, is_active) VALUES ('user-assistant', 1, 1, 'Asistente Demo', "
        r"'assistant', 'pbkdf2-sha256$1$cGlu', 'c2FsdA==', 0)",
    "UPDATE products SET pending_review = 1, created_by_user_id = 'user-assistant' "
        "WHERE id = 'prod-1'",
    'INSERT INTO cash_sessions (id, created_at, updated_at, opened_at, '
        "opening_float, status, opened_by_user_id) VALUES ('sess-1', 1, 1, 1, "
        "10000, 'open', 'user-admin')",
    'INSERT INTO sales (id, created_at, updated_at, receipt_number, '
        'cash_session_id, occurred_at, subtotal, total, user_id) VALUES '
        "('sale-1', 1, 1, 1, 'sess-1', 1, 8700, 8700, 'user-assistant')",
    'INSERT INTO sale_lines (id, created_at, updated_at, sale_id, product_id, '
        'packaging_id, product_name, packaging_name, factor, packaging_quantity, '
        "base_quantity, unit_price, subtotal, base_unit_cost) VALUES ('sl-1', 1, "
        "1, 'sale-1', 'prod-1', 'pack-crate', 'Cerveza Pilsen 650ml retornable', "
        "'Jaba x12', 12, 1, 12, 4500, 8700, 310)",
    'INSERT INTO sale_payments (id, created_at, updated_at, sale_id, method, '
        "amount) VALUES ('sp-1', 1, 1, 'sale-1', 'cash', 8700)",
  ]) {
    raw.execute(sql);
  }
}

/// The slice of the raw sqlite3 database the fixtures use.
typedef _RawDatabase = ({void Function(String sql) execute});

Future<void> _insertUserRow(AppDatabase database) => database
    .into(database.usersTable)
    .insert(
      UsersTableCompanion.insert(
        id: const Value('user-1'),
        name: 'Rosa',
        role: 'admin',
        pinHash: r'pbkdf2-sha256$1$cGlu',
        pinSalt: 'c2FsdA==',
        recoveryHash: const Value(r'pbkdf2-sha256$1$cmVj'),
        recoverySalt: const Value('c2FsdA=='),
        createdAt: 1,
        updatedAt: 1,
      ),
    );

Future<void> _insertOpenSession(AppDatabase database, String id) => database
    .into(database.cashSessionsTable)
    .insert(
      CashSessionsTableCompanion.insert(
        id: Value(id),
        openedAt: 1,
        openingFloat: 10000,
        status: CashSessionStatus.open,
        openedByUserId: 'user-1',
        createdAt: 1,
        updatedAt: 1,
      ),
    );

/// AppDatabase pinned at an older [version], for writing a fixture **at** that
/// version.
///
/// The obvious way — inserting through a plain `AppDatabase` over `startAt(n)` —
/// does not do what it says. The first insert opens the database, and opening runs
/// `onUpgrade` up to `latestSchemaVersion`, so the rows land *after* the
/// migration they were meant to survive. That went unnoticed while the latest
/// version was the target of every test, and surfaced at v3: the "v1 data" was
/// being written at v2. Pinning `schemaVersion` makes the open a no-op, the rows
/// go in at [version], and the migration under test is the next open.
class _AppDatabaseAt extends AppDatabase {
  _AppDatabaseAt(super.executor, {required this.version});

  final int version;

  @override
  int get schemaVersion => version;
}
