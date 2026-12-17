import 'package:drift/drift.dart' show Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/credential_hasher.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/seeds/demo_seed.dart';
import 'package:licoreria_system/core/ruc/ruc_rules.dart';
import 'package:licoreria_system/core/utils/search_text.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_type.dart';

import '../../../support/test_database.dart';

/// The demo seed, and the net that stands in for the write path until Phase 1.
///
/// The seed writes with **raw drift companions**, without passing through any
/// repository, so nothing enforces the invariants whose declared mechanism is
/// code. Today that means nothing stops it from seeding a product without its
/// factor-1 packaging (INV-02) or a returnable whose deposit is null (INV-07).
///
/// The second group below therefore asserts the seeded dataset against **all 26
/// invariants**, including the ones with no enforcing code yet. It is a temporary net
/// with a permanent second use: it exercises the real indexes and `CHECK`s against
/// realistic data instead of against hand-built cases.
///
/// Invariants that need rows this instalment does not seed — sales, cash
/// sessions — are asserted as "no violations among zero rows". That looks
/// vacuous and is not: the queries are written now, so the day Phase 2 seeds the
/// history they start failing rather than start existing.
void main() {
  late AppDatabase db;

  setUp(() async {
    db = openTestDatabase();
    await DemoSeed.apply(db);
  });

  tearDown(() => db.close());

  /// A database with the catalog and no users: what they recorded goes first.
  Future<void> removeUsers() async {
    await db.delete(db.tabMovementsTable).go();
    await db.delete(db.usersTable).go();
  }

  group('what the seed loads', () {
    test(
      'should load the administrator and the assistant of the document',
      () async {
        // Arrange & Act
        final users = await db.select(db.usersTable).get();

        // Assert
        expect(
          users.map((u) => (u.name, u.role)),
          unorderedEquals([
            (DemoSeed.demoAdminName, 'admin'),
            (DemoSeed.demoAssistantName, 'assistant'),
          ]),
        );
      },
    );

    test('BR-111, BR-116: the documented demo PINs and recovery code verify '
        'against the precomputed hashes', () async {
      // Arrange
      final users = await db.select(db.usersTable).get();
      final admin = users.singleWhere((u) => u.role == 'admin');
      final assistant = users.singleWhere((u) => u.role == 'assistant');
      final hasher = CredentialHasher();

      // Act & Assert
      // The real hasher at the real cost: if the constants drift from the
      // algorithm, the demo cannot be signed in to, and this is where it shows.
      expect(
        await hasher.verify(DemoSeed.demoAdminPin, (
          hash: admin.pinHash,
          salt: admin.pinSalt,
        )),
        isTrue,
      );
      expect(
        await hasher.verify(DemoSeed.demoRecoveryCode.replaceAll('-', ''), (
          hash: admin.recoveryHash!,
          salt: admin.recoverySalt!,
        )),
        isTrue,
      );
      expect(
        await hasher.verify(DemoSeed.demoAssistantPin, (
          hash: assistant.pinHash,
          salt: assistant.pinSalt,
        )),
        isTrue,
      );
    });

    test('should add the users to a database seeded before Phase 2', () async {
      // Arrange
      await removeUsers();

      // Act
      final seeded = await DemoSeed.apply(db);

      // Assert
      // The catalog is there and stays as it was; the users come back.
      expect(seeded, isTrue);
      expect(await db.select(db.usersTable).get(), hasLength(2));
    });

    test('Q3: should never add the demo users to a store that is not the '
        'demo one', () async {
      // Arrange — her store, with its catalog, and no users yet: a SEED=demo
      // build launched on the store's PC.
      await removeUsers();
      await db.customStatement(
        "UPDATE store SET trade_name = 'Bodega Ficticia'",
      );

      // Act
      final seeded = await DemoSeed.apply(db);

      // Assert
      expect(seeded, isFalse);
      expect(await db.select(db.usersTable).get(), isEmpty);
    });

    test('Q3: should seed nothing into a store set up by the wizard with no '
        'products yet', () async {
      // Arrange
      final fresh = openTestDatabase();
      addTearDown(fresh.close);
      await fresh.customStatement(
        'INSERT INTO store (id, trade_name, ruc, address, nrus_category, '
        "created_at, updated_at) VALUES ('store', 'Bodega Ficticia', "
        "'00000000000', 'Calle Ficticia 1', '1', 1, 1)",
      );

      // Act
      final seeded = await DemoSeed.apply(fresh);

      // Assert
      expect(seeded, isFalse);
      expect(await fresh.select(fresh.usersTable).get(), isEmpty);
      expect(await fresh.select(fresh.productsTable).get(), isEmpty);
      final store = await fresh.select(fresh.storeTable).getSingle();
      expect(store.tradeName, 'Bodega Ficticia');
    });

    test('should load the twelve products of the document', () async {
      // Arrange & Act
      final products = await db.select(db.productsTable).get();

      // Assert
      expect(products, hasLength(12));
    });

    test(
      'should load the five categories and the eighteen packagings',
      () async {
        // Arrange & Act
        final categories = await db.select(db.categoriesTable).get();
        final packagings = await db.select(db.packagingsTable).get();

        // Assert
        expect(categories.map((c) => c.name).toSet(), {
          'Cerveza',
          'Gaseosa',
          'Agua',
          'Ron',
          'Envases',
        });
        expect(packagings, hasLength(18));
      },
    );

    test('should load the six returnable links, including a crate that implies '
        'two returnable types', () async {
      // Arrange & Act
      final links = await db.select(db.packagingReturnablesTable).get();
      final packagings = await db.select(db.packagingsTable).get();
      final crate = packagings.firstWhere(
        (p) => p.factor == 12 && p.price == 4500,
      );
      final crateLinks = links.where((l) => l.packagingId == crate.id).toList();

      // Assert
      // BR-31: a crate of twelve involves twelve bottles **and** one crate. This is
      // the case the bridge table exists for.
      expect(links, hasLength(6));
      expect(crateLinks, hasLength(2));
      expect(crateLinks.map((l) => l.quantity).toSet(), {12, 1});
    });

    test(
      'should use fictional business data, because the repository is public',
      () async {
        // Arrange & Act
        final store = await db.select(db.storeTable).getSingle();
        final customers = await db.select(db.customersTable).get();
        final suppliers = await db.select(db.suppliersTable).get();

        // Assert
        // The practical defence against real data leaking into a public repository:
        // every value is invented and obviously fake.
        expect(store.tradeName, 'Licorería Demo');
        expect(store.ruc, '00000000000');
        expect(store.address, 'Av. Ficticia 123, Cusco');
        expect(store.nrusCategory, '2');
        expect(store.cutoffHour, 300);
        expect(store.discountEnabled, isFalse);
        expect(customers.map((c) => c.name).toSet(), {
          'Cliente Uno',
          'Cliente Dos',
          'Cliente Tres',
        });
        expect(suppliers.map((s) => s.ruc), contains(isNull));
      },
    );

    test('BR-122: should seed a supplier RUC that passes the check, so '
        'editing it shows no error, and one supplier with none', () async {
      // Arrange & Act
      final suppliers = {
        for (final supplier in await db.select(db.suppliersTable).get())
          supplier.name: supplier,
      };

      // Assert
      final demo = suppliers['Distribuidora Demo SAC']!;
      expect(demo.ruc, '20000000001');
      expect(RucRules.ruc(demo.ruc!, context: 'test'), isNull);
      expect(suppliers['Proveedor Sin RUC']!.ruc, isNull);
    });

    test('should cover the edge cases the document asks for', () async {
      // Arrange & Act
      final products = await db.select(db.productsTable).get();
      final packagings = await db.select(db.packagingsTable).get();
      final byName = {for (final p in products) p.name: p};

      // Assert
      // A product below its reorder level, for the restocking panel (BR-64).
      final guarana = byName['Gaseosa Guaraná 1.5L']!;
      expect(guarana.currentStock, lessThanOrEqualTo(guarana.reorderLevel));

      // A product at zero stock.
      expect(byName['Cerveza Pilsen 305ml']!.currentStock, 0);

      // An inactive product: hidden from the POS, keeps its history.
      expect(byName['Agua San Luis 2.5L']!.isActive, isFalse);

      // A product that cannot be chilled at all, so the toggle never appears.
      expect(byName['Gaseosa Kola Real 3L']!.isChillable, isFalse);

      // A chillable product with a packaging that offers no chilling anyway
      // (BR-17): the Agua Cielo pack.
      final cieloPack = packagings.firstWhere((p) => p.factor == 15);
      expect(byName['Agua Cielo 625ml']!.isChillable, isTrue);
      expect(cieloPack.chilledSurcharge, isNull);
      expect(cieloPack.barcode, isNull);

      // A surcharge that does not scale with the factor (BR-16): the crate adds
      // S/5.00, not twelve times the bottle's S/1.00.
      final crate = packagings.firstWhere(
        (p) => p.factor == 12 && p.price == 4500,
      );
      expect(crate.chilledSurcharge, 500);
    });

    test(
      'should record opening stock as movements rather than as a number',
      () async {
        // Arrange & Act
        final movements = await db.select(db.stockMovementsTable).get();

        // Assert
        // `opening_stock` has a type of its own so the first count is never confused
        // with a later correction, and the stock arrives through the movements
        // because the movement is the truth (BR-60).
        expect(movements, isNotEmpty);
        expect(movements.every((m) => m.type == 'opening_stock'), isTrue);
      },
    );

    test('should not seed twice, and should say so', () async {
      // Arrange
      final productsBefore = await db.select(db.productsTable).get();

      // Act
      final seeded = await DemoSeed.apply(db);

      // Assert
      // Idempotent in the practical sense: if the database has data it does not
      // seed. Otherwise a second run would collide with the barcode index and
      // fail in a way that looks like a schema bug.
      expect(seeded, isFalse);
      expect(
        await db.select(db.productsTable).get(),
        hasLength(productsBefore.length),
      );
    });
  });

  group('seeded demo data satisfies all 26 invariants', () {
    test('INV-01: exactly one default packaging per active product', () async {
      // Arrange & Act
      final packagings = await db.select(db.packagingsTable).get();
      final products = await db.select(db.productsTable).get();

      // Assert
      for (final product in products.where((p) => p.isActive)) {
        final defaults = packagings.where(
          (p) => p.productId == product.id && p.isDefault && p.isActive,
        );
        // "At most one" is the index; "at least one" is the half that needs code,
        // and the seed has to satisfy both even though only one is enforced.
        expect(defaults, hasLength(1), reason: product.name);
      }
    });

    test('INV-02: every product has a packaging with factor 1', () async {
      // Arrange & Act
      final packagings = await db.select(db.packagingsTable).get();
      final products = await db.select(db.productsTable).get();

      // Assert
      // The invariant with no enforcing code until Phase 1. This assertion is the
      // whole reason this group exists.
      for (final product in products) {
        expect(
          packagings.any((p) => p.productId == product.id && p.factor == 1),
          isTrue,
          reason: '${product.name} has no factor-1 packaging',
        );
      }
    });

    test('INV-03: no two active packagings share a factor', () async {
      // Arrange & Act
      final packagings = await db.select(db.packagingsTable).get();
      final seen = <String>{};

      // Assert
      for (final packaging in packagings.where((p) => p.isActive)) {
        final key = '${packaging.productId}|${packaging.factor}';
        expect(seen.add(key), isTrue, reason: 'duplicate factor: $key');
      }
    });

    test('INV-04: barcodes are unique among live packagings', () async {
      // Arrange & Act
      final packagings = await db.select(db.packagingsTable).get();
      final barcodes = packagings
          .map((p) => p.barcode)
          .whereType<String>()
          .toList();

      // Assert
      expect(barcodes.toSet(), hasLength(barcodes.length));
      // And several nulls coexist, which is the common case (BR-03).
      expect(packagings.where((p) => p.barcode == null).length, greaterThan(1));
    });

    test('INV-05: chilled_surcharge only on a chillable product', () async {
      // Arrange & Act
      final packagings = await db.select(db.packagingsTable).get();
      final products = {
        for (final p in await db.select(db.productsTable).get()) p.id: p,
      };

      // Assert
      // Phase 1 by declaration — it involves another table, so it is validated in
      // the repository. The seed still has to respect it.
      for (final packaging in packagings) {
        if (packaging.chilledSurcharge != null) {
          expect(
            products[packaging.productId]!.isChillable,
            isTrue,
            reason: packaging.name,
          );
        }
      }
    });

    test('INV-06: a returnable product is not chillable', () async {
      // Arrange & Act
      final products = await db.select(db.productsTable).get();

      // Assert
      expect(products.where((p) => p.isReturnable && p.isChillable), isEmpty);
    });

    test('INV-07: a returnable has exactly one factor-1 sale packaging with a '
        'non-null deposit', () async {
      // Arrange & Act
      final packagings = await db.select(db.packagingsTable).get();
      final returnables = (await db.select(db.productsTable).get()).where(
        (p) => p.isReturnable,
      );

      // Assert
      // Phase 1 by declaration. The deposit is that packaging's price (BR-30), and
      // a null deposit would make the returnable uncharge_able at the counter.
      for (final returnable in returnables) {
        final deposits = packagings.where(
          (p) =>
              p.productId == returnable.id &&
              p.factor == 1 &&
              p.type != PackagingType.purchase,
        );
        expect(deposits, hasLength(1), reason: returnable.name);
        expect(deposits.single.price, isNotNull, reason: returnable.name);
      }
    });

    test('INV-08: packaging_returnables references only returnables, without '
        'repeats', () async {
      // Arrange & Act
      final links = await db.select(db.packagingReturnablesTable).get();
      final products = {
        for (final p in await db.select(db.productsTable).get()) p.id: p,
      };
      final seen = <String>{};

      // Assert
      // Both clauses are Phase 1 code. The second one is conditional uniqueness
      // and would fit a partial unique index — raised for review rather than
      // changed unilaterally, and asserted here in the meantime.
      for (final link in links) {
        expect(products[link.returnableProductId]!.isReturnable, isTrue);
        expect(
          seen.add('${link.packagingId}|${link.returnableProductId}'),
          isTrue,
        );
      }
    });

    test('INV-09: a sale packaging always has a price', () async {
      // Arrange & Act
      final packagings = await db.select(db.packagingsTable).get();

      // Assert
      for (final packaging in packagings) {
        if (packaging.type != PackagingType.purchase) {
          expect(packaging.price, isNotNull, reason: packaging.name);
        }
      }
    });

    test('INV-10: payments sum exactly to the total', () async {
      // Arrange & Act
      final violations = await db.customSelect('''
            SELECT s.id FROM sales s
            WHERE s.status = 'completed'
              AND s.total != COALESCE(
                (SELECT SUM(amount) FROM sale_payments p WHERE p.sale_id = s.id),
                -1
              )
          ''').get();

      // Assert
      // Zero rows today: the history is Phase 2. The query is written now so it
      // starts failing the day the history arrives, rather than starting to exist.
      expect(violations, isEmpty);
    });

    test('INV-11: every sale belongs to an open session at the time', () async {
      // Arrange & Act
      final violations = await db.customSelect('''
            SELECT s.id FROM sales s
            LEFT JOIN cash_sessions c ON c.id = s.cash_session_id
            WHERE c.id IS NULL
          ''').get();

      // Assert
      expect(violations, isEmpty);
    });

    test('INV-12: receipt numbers are unique', () async {
      // Arrange & Act
      final violations = await db
          .customSelect(
            'SELECT receipt_number FROM sales '
            'GROUP BY receipt_number HAVING COUNT(*) > 1',
          )
          .get();

      // Assert
      expect(violations, isEmpty);
    });

    test('INV-13: a voided sale has a reason and a void timestamp', () async {
      // Arrange & Act
      final violations = await db
          .customSelect(
            "SELECT id FROM sales WHERE status = 'voided' "
            'AND (void_reason IS NULL OR voided_at IS NULL)',
          )
          .get();

      // Assert
      expect(violations, isEmpty);
    });

    test(
      'INV-14: the ID number is present above the threshold with a Boleta',
      () async {
        // Arrange
        final threshold = await db
            .customSelect(
              "SELECT value FROM parameters WHERE key = 'id_number_threshold'",
            )
            .getSingle();

        // Act
        final violations = await db
            .customSelect(
              "SELECT id FROM sales WHERE issued_document = 'boleta' "
              'AND total > ? AND customer_id_number IS NULL',
              variables: [Variable<int>(threshold.read<int>('value'))],
            )
            .get();

        // Assert
        // Read from `parameters`, never as a literal. A `70000` appearing in a
        // condition is a defect (BR-53), and that includes this test.
        expect(threshold.read<int>('value'), 70000);
        expect(violations, isEmpty);
      },
    );

    test('INV-15: at most one open cash session', () async {
      // Arrange & Act
      final open = await db
          .customSelect("SELECT id FROM cash_sessions WHERE status = 'open'")
          .get();

      // Assert
      expect(open.length, lessThanOrEqualTo(1));
    });

    test('INV-16: withdrawals, deposits, voids and external withdrawals carry '
        'a reason', () async {
      // Arrange & Act
      final violations = await db.customSelect('''
            SELECT id FROM cash_movements
            WHERE type IN ('withdrawal','cash_deposit','void','external_withdrawal')
              AND reason IS NULL
          ''').get();

      // Assert
      expect(violations, isEmpty);
    });

    test(
      'INV-17: a closed session has a counted amount and a variance',
      () async {
        // Arrange & Act
        final violations = await db.customSelect('''
            SELECT id FROM cash_sessions
            WHERE status = 'closed'
              AND (counted_amount IS NULL OR variance IS NULL
                   OR expected_amount IS NULL OR closed_at IS NULL)
          ''').get();

        // Assert
        expect(violations, isEmpty);
      },
    );

    test('INV-18: current_stock equals the sum of movements', () async {
      // Arrange & Act
      final violations = await db.customSelect('''
            SELECT p.id, p.name FROM products p
            WHERE p.current_stock != COALESCE((
              SELECT SUM(m.base_quantity) FROM stock_movements m
              WHERE m.product_id = p.id AND m.deleted_at IS NULL
            ), 0)
          ''').get();

      // Assert
      // The seed records opening stock through `InventoryLocalDataSource`, so this
      // also confirms the seed uses the same path the app does rather than writing
      // the cache by hand.
      expect(violations.map((row) => row.read<String>('name')), isEmpty);
    });

    test('INV-19: shrinkage, adjustment, own use and external withdrawal carry '
        'a reason', () async {
      // Arrange & Act
      final violations = await db.customSelect('''
            SELECT id FROM stock_movements
            WHERE type IN ('shrinkage','adjustment','own_use','external_withdrawal')
              AND reason IS NULL
          ''').get();

      // Assert
      expect(violations, isEmpty);
    });

    test('INV-20: average cost is never negative', () async {
      // Arrange & Act
      final violations = await db
          .customSelect('SELECT id FROM products WHERE average_cost < 0')
          .get();

      // Assert
      expect(violations, isEmpty);
    });

    test('INV-21: reference_type is null or from the list', () async {
      // Arrange & Act
      final violations = await db.customSelect('''
            SELECT id FROM stock_movements
            WHERE reference_type IS NOT NULL
              AND reference_type NOT IN ('sale','purchase','void')
          ''').get();

      // Assert
      expect(violations, isEmpty);
    });

    test('INV-22: tab_balance equals charges minus payments', () async {
      // Arrange & Act
      final violations = await db.customSelect('''
            SELECT c.id, c.name FROM customers c
            WHERE c.tab_balance != COALESCE((
              SELECT SUM(CASE WHEN t.type = 'charge' THEN t.amount ELSE -t.amount END)
              FROM tab_movements t
              WHERE t.customer_id = c.id AND t.deleted_at IS NULL
                AND t.voided_at IS NULL
            ), 0)
          ''').get();

      // Assert
      expect(violations.map((row) => row.read<String>('name')), isEmpty);
      // Not because every balance is zero: two customers owe from before
      // (BR-84, `03-test-data.md`).
      final customers = await db.select(db.customersTable).get();
      expect(
        {
          for (final c in customers)
            if (c.tabBalance != 0) c.name: c.tabBalance,
        },
        {'Cliente Uno': 4500, 'Cliente Dos': 12000},
      );
    });

    test('INV-23: a tab payment always has a customer', () async {
      // Arrange & Act
      final violations = await db.customSelect('''
            SELECT p.id FROM sale_payments p
            JOIN sales s ON s.id = p.sale_id
            WHERE p.method = 'tab' AND s.customer_id IS NULL
          ''').get();

      // Assert
      expect(violations, isEmpty);
    });

    test('INV-24: at least one active administrator exists', () async {
      // Arrange & Act
      final admins = await db
          .customSelect(
            "SELECT id FROM users WHERE role = 'admin' "
            'AND is_active = 1 AND deleted_at IS NULL',
          )
          .get();

      // Assert
      expect(admins, isNotEmpty);
    });

    test('INV-25: no assistant holds a recovery code', () async {
      // Arrange & Act
      final violations = await db
          .customSelect(
            "SELECT id FROM users WHERE role = 'assistant' "
            'AND (recovery_hash IS NOT NULL OR recovery_salt IS NOT NULL)',
          )
          .get();

      // Assert
      expect(violations, isEmpty);
    });

    test('INV-26: no two suppliers share a name or a RUC', () async {
      // Arrange & Act
      final suppliers = (await db.select(db.suppliersTable).get())
          .where((s) => s.deletedAt == null)
          .toList();

      // Assert — the name as the save compares it (BR-127).
      expect(suppliers, isNotEmpty);
      final names = {
        for (final s in suppliers) SearchText.normalize(s.name.trim()),
      };
      expect(names, hasLength(suppliers.length));
      final rucs = suppliers.map((s) => s.ruc).whereType<String>().toList();
      expect(rucs.toSet(), hasLength(rucs.length));
    });
  });
}
