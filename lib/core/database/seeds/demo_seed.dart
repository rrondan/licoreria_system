import 'package:drift/drift.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/datasources/inventory_local_data_source.dart';
import 'package:licoreria_system/core/datasources/tab_local_data_source.dart';
import 'package:licoreria_system/core/utils/clock.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_type.dart';

/// The demo dataset — `docs/domain/03-test-data.md`.
///
/// Loaded with `--dart-define=SEED=demo`. Without the flag the database starts empty,
/// and **seeds never run in a release build** without it.
///
/// The seed serves two purposes and the second matters more: developing without the
/// store's PC, and **exercising every edge case in the domain**. Ten ordinary products
/// would be worthless — the bugs live in the returnable with a partial exchange, the
/// pack with no barcode, and the product that is chillable while one of its packagings
/// is not.
///
/// ## What is here and what is not
///
/// This is the **Phase 0 instalment**: store, catalog, returnable links, customers,
/// suppliers and opening stock, plus what two customers owed from before (BR-82, BR-84).
/// The 200 sales, 45 cash sessions and 6 purchases are
/// not here: `HistorySeed` writes them after this data, only with
/// `--dart-define=SEED=history`, without the returnable refunds (nothing records one)
/// and without the NRUS month total.
///
/// They were deferred for a reason worth keeping written down: the
/// invariants that protect them — INV-10, 11, 12, 15, 17, 22, 23 — are all Phase 2. A
/// generator written now would have to uphold them on its own, which is a second,
/// untested rule set running beside the real one; when the real one arrives and the
/// two disagree, the defect surfaces in the data and gets investigated in the code.
/// Nothing in Phase 0 read a sale anyway. The decision and its conditions are
/// recorded in `03-test-data.md`.
///
/// The history is written **through the app's own datasources**, not through raw
/// companions like this file, so the invariants protect it and seeding doubles as an
/// exercise of the sale-recording path.
///
/// ## What this file owes in the meantime
///
/// Because it writes with raw companions, nothing stops it from seeding a product
/// without its factor-1 packaging — INV-02 is Phase 1 and has no enforcing code yet.
/// `test/core/database/seeds/demo_seed_test.dart` asserts the output against **all 26
/// invariants**, including the ones with no code behind them. That is the only net
/// until Phase 1 brings the write path.
///
/// ## Fictional data
///
/// Every business value is invented and obviously fake: this repository is public.
/// The RUC is `00000000000`, invalid on purpose. Brands are real Peruvian market names
/// so the catalog is recognisable while testing; the prices are round and toy-like and
/// are attributed to no real store. The content stays in **Spanish** because it is
/// what appears on screen and on the receipt — it is data, not identifiers.
abstract final class DemoSeed {
  /// The value `--dart-define=SEED` must carry.
  static const String flagValue = 'demo';

  /// The value that also loads the trading history, after this data.
  static const String historyFlagValue = 'history';

  /// Whether this build was compiled to hold demo data, with either flag.
  static const bool isDemoBuild =
      String.fromEnvironment('SEED') == flagValue ||
      String.fromEnvironment('SEED') == historyFlagValue;

  /// Loads the demo data, unless the database already holds some.
  ///
  /// Returns `true` if it seeded anything: the two users, the catalog, or both.
  /// Nothing goes into a store that is not the demo store (PR #5 review Q3).
  /// Idempotent in the practical sense
  /// (`03-test-data.md`): if there is data, it does not seed and says so, rather
  /// than duplicating a catalog or failing on a unique index.
  ///
  /// Ids are generated at seeding time rather than hardcoded, so seeding twice
  /// produces different data — which is fine, and keeps anything from depending on
  /// a literal id.
  ///
  /// [at] dates what it loads at another moment than now.
  static Future<bool> apply(AppDatabase database, {DateTime? at}) async {
    // Relative to the execution date, never absolute. A seed with fixed dates ages
    // and stops testing the business day.
    final now = (at ?? DateTime.now()).toUtc().millisecondsSinceEpoch;
    final clock = at == null ? const Clock() : _DatedClock(at);

    final existing = await database.select(database.productsTable).get();
    final store = await database.select(database.storeTable).getSingleOrNull();

    // Users first, on their own condition: a demo database seeded before Phase 2
    // has a catalog and no users, and without this it would never get the two
    // demo users that let it be opened at all.
    //
    // **Only into a demo database** — an empty one, or one whose store is the
    // demo store. Decided by the shopkeeper on 2026-12-09 (PR #5 review,
    // question 3): a SEED=demo build launched on the store's PC must never add
    // an administrator with a public PIN beside the real catalog.
    final isEmpty = existing.isEmpty && store == null;
    final isDemo = store?.tradeName == demoTradeName;
    final seededUsers = (isEmpty || isDemo) && await _seedUsers(database, now);

    // The catalog only into an empty database. A store set up by the wizard
    // with no products yet is a real store: seeding there would put the demo
    // catalog beside it, and the demo store row would collide with hers.
    if (!isEmpty) return seededUsers;

    await database.transaction(() async {
      await _seedStore(database, now);
      final categories = await _seedCategories(database, now);
      final products = await _seedProducts(database, now, categories);
      final packagings = await _seedPackagings(database, now, products);
      await _seedReturnableLinks(database, now, products, packagings);
      await _seedCustomers(database, now);
      await _seedSuppliers(database, now);
    });

    // Outside the transaction on purpose: opening stock goes through the same
    // datasource the app uses, so the movements and the cached stock are written
    // by the code INV-18 covers rather than by a second path that only the seed
    // knows about.
    await _seedOpeningStock(
      database,
      clock,
      now,
      await _productIdsByName(database),
    );
    await _seedTabs(database, clock, now);

    return true;
  }

  /// The administrator and the assistant — ADR-0036, `03-test-data.md`.
  ///
  /// Their PINs are **1234** and **5678**, and the administrator's recovery
  /// code is **RECU-PERA-2345**: fictional, and written down in the test-data
  /// document because a demo nobody can sign in to is no demo.
  ///
  /// The hashes are precomputed with the real algorithm and the default cost,
  /// with fixed salts, so seeding does not spend a second of PBKDF2 every time a
  /// test loads it. `demo_seed_test.dart` proves each one verifies against its
  /// PIN. Fixed salts are acceptable here and nowhere else: the PINs are public.
  static Future<bool> _seedUsers(AppDatabase database, int now) async {
    final existing = await database.usersTable.count().getSingle();
    if (existing > 0) return false;

    await database.batch(
      (batch) => batch.insertAll(database.usersTable, [
        UsersTableCompanion.insert(
          name: demoAdminName,
          role: 'admin',
          pinHash: _adminPinHash,
          pinSalt: 'ZGVtby1hZG1pbi1waW4hIQ==',
          recoveryHash: const Value(_adminRecoveryHash),
          recoverySalt: const Value('ZGVtby1hZG1pbi1yZWNvdg=='),
          createdAt: now,
          updatedAt: now,
        ),
        UsersTableCompanion.insert(
          name: demoAssistantName,
          role: 'assistant',
          pinHash: _assistantPinHash,
          pinSalt: 'ZGVtby1hc3Npc3QtcGluIQ==',
          createdAt: now,
          updatedAt: now,
        ),
      ]),
    );
    return true;
  }

  /// How a demo database is recognised — 03-test-data.md, "Rules for the
  /// fictional data". The demo users go only into a store with this name, or
  /// into an empty database.
  static const String demoTradeName = 'Licorería Demo';

  static const String demoAdminName = 'Dueña Demo';
  static const String demoAssistantName = 'Asistente Demo';
  static const String demoAdminPin = '1234';
  static const String demoAssistantPin = '5678';
  static const String demoRecoveryCode = 'RECU-PERA-2345';

  static const String _adminPinHash =
      r'pbkdf2-sha256$120000$aNxKxVryAAnUXrxMPdZwRafKfEbeuQF9v4TYS63DHr0=';
  static const String _adminRecoveryHash =
      r'pbkdf2-sha256$120000$ZRtggA6YCFlchup6h4n4RQie3WhJld1pPnmFYgdGwlY=';
  static const String _assistantPinHash =
      r'pbkdf2-sha256$120000$TdvQDFPxUu7bVkS2rNonXtz0H4na+lkjIIaQxpgFgFY=';

  static Future<void> _seedStore(AppDatabase database, int now) {
    return database
        .into(database.storeTable)
        .insert(
          StoreTableCompanion.insert(
            id: const Value('store'),
            // Mandatory fictional values — 03-test-data.md.
            tradeName: demoTradeName,
            ruc: '00000000000',
            address: 'Av. Ficticia 123, Cusco',
            phone: const Value('999999999'),
            nrusCategory: '2',
            cutoffHour: const Value(300),
            receiptFooter: const Value(
              'Documento sin valor tributario. Gracias por su compra.',
            ),
            createdAt: now,
            updatedAt: now,
          ),
        );
  }

  static Future<Map<String, String>> _seedCategories(
    AppDatabase database,
    int now,
  ) async {
    const names = ['Cerveza', 'Gaseosa', 'Agua', 'Ron', 'Envases'];
    final ids = <String, String>{};

    for (var i = 0; i < names.length; i++) {
      final row = await database
          .into(database.categoriesTable)
          .insertReturning(
            CategoriesTableCompanion.insert(
              name: names[i],
              sortOrder: Value(i),
              createdAt: now,
              updatedAt: now,
            ),
          );
      ids[names[i]] = row.id;
    }
    return ids;
  }

  static Future<Map<String, String>> _seedProducts(
    AppDatabase database,
    int now,
    Map<String, String> categories,
  ) async {
    // The twelve products of 03-test-data.md, each covering a case the model has
    // to survive. The comment on each one is the case, not the product.
    final definitions = <_ProductDefinition>[
      // The central case: returnable involved, two returnable types, a surcharge
      // that does not scale with the factor.
      const _ProductDefinition(
        'Cerveza Pilsen 650ml retornable',
        'Cerveza',
        isChillable: true,
        reorderLevel: 24,
      ),
      // Same commercial brand as #1 but a different product (BR-07); both
      // packagings carry barcodes.
      const _ProductDefinition(
        'Cerveza Pilsen 355ml lata',
        'Cerveza',
        isChillable: true,
        reorderLevel: 12,
      ),
      // Second returnable, sharing a returnable type with #1 — which is how the
      // seed proves returnable stock is global rather than per product.
      const _ProductDefinition(
        'Cerveza Cusqueña 620ml retornable',
        'Cerveza',
        isChillable: true,
        reorderLevel: 12,
      ),
      // Pack with no barcode, and a packaging that does not allow chilling even
      // though the product does.
      const _ProductDefinition('Agua Cielo 625ml', 'Agua', isChillable: true),
      // Cannot be chilled: the toggle must not appear at all.
      const _ProductDefinition('Gaseosa Kola Real 3L', 'Gaseosa'),
      const _ProductDefinition(
        'Gaseosa Inca Kola 500ml',
        'Gaseosa',
        isChillable: true,
      ),
      // Expensive, no chilling. Used to reach the S/700 threshold by quantity.
      const _ProductDefinition('Ron Cartavio 750ml', 'Ron'),
      // Seeded **below** its reorder level, so the restocking panel has something
      // to show.
      const _ProductDefinition(
        'Gaseosa Guaraná 1.5L',
        'Gaseosa',
        isChillable: true,
        reorderLevel: 24,
      ),
      // Zero stock.
      const _ProductDefinition(
        'Cerveza Pilsen 305ml',
        'Cerveza',
        isChillable: true,
      ),
      // Inactive: hidden from the POS, keeps its history.
      const _ProductDefinition('Agua San Luis 2.5L', 'Agua', isActive: false),
      // The two returnables. Their price *is* the deposit (BR-30), and neither is
      // chillable — INV-06 would reject it.
      const _ProductDefinition(
        'Botella 650ml retornable',
        'Envases',
        isReturnable: true,
      ),
      const _ProductDefinition(
        'Jaba plástica x12',
        'Envases',
        isReturnable: true,
      ),
    ];

    final ids = <String, String>{};
    for (final definition in definitions) {
      final row = await database
          .into(database.productsTable)
          .insertReturning(
            ProductsTableCompanion.insert(
              name: definition.name,
              categoryId: categories[definition.category]!,
              reorderLevel: Value(definition.reorderLevel),
              isReturnable: Value(definition.isReturnable),
              isChillable: Value(definition.isChillable),
              isActive: Value(definition.isActive),
              createdAt: now,
              updatedAt: now,
            ),
          );
      ids[definition.name] = row.id;
    }
    return ids;
  }

  static Future<Map<String, String>> _seedPackagings(
    AppDatabase database,
    int now,
    Map<String, String> products,
  ) async {
    // Prices in céntimos. `null` surcharge means the packaging offers no chilling
    // even when the product allows it (BR-17) — the Agua Cielo pack and the Inca
    // Kola pack are the two cases that exercise it.
    final definitions = <_PackagingDefinition>[
      const _PackagingDefinition(
        'Cerveza Pilsen 650ml retornable',
        'Unidad',
        1,
        price: 400,
        chilledSurcharge: 100,
        barcode: '7750182001019',
        isDefault: true,
        type: PackagingType.both,
      ),
      const _PackagingDefinition(
        'Cerveza Pilsen 650ml retornable',
        'Jaba x12',
        12,
        price: 4500,
        chilledSurcharge: 500,
      ),
      const _PackagingDefinition(
        'Cerveza Pilsen 355ml lata',
        'Unidad',
        1,
        price: 350,
        chilledSurcharge: 50,
        barcode: '7750182002016',
        isDefault: true,
        type: PackagingType.both,
      ),
      const _PackagingDefinition(
        'Cerveza Pilsen 355ml lata',
        'Six-pack',
        6,
        price: 2000,
        chilledSurcharge: 200,
        barcode: '7750182002023',
      ),
      const _PackagingDefinition(
        'Cerveza Cusqueña 620ml retornable',
        'Unidad',
        1,
        price: 500,
        chilledSurcharge: 100,
        barcode: '7750182003013',
        isDefault: true,
        type: PackagingType.both,
      ),
      const _PackagingDefinition(
        'Cerveza Cusqueña 620ml retornable',
        'Jaba x12',
        12,
        price: 5500,
        chilledSurcharge: 500,
      ),
      const _PackagingDefinition(
        'Agua Cielo 625ml',
        'Unidad',
        1,
        price: 150,
        chilledSurcharge: 50,
        barcode: '7751271004010',
        isDefault: true,
        type: PackagingType.both,
      ),
      // No barcode and no surcharge, on a chillable product.
      const _PackagingDefinition(
        'Agua Cielo 625ml',
        'Paquete x15',
        15,
        price: 1800,
      ),
      const _PackagingDefinition(
        'Gaseosa Kola Real 3L',
        'Unidad',
        1,
        price: 600,
        barcode: '7751271005017',
        isDefault: true,
        type: PackagingType.both,
      ),
      const _PackagingDefinition(
        'Gaseosa Inca Kola 500ml',
        'Unidad',
        1,
        price: 250,
        chilledSurcharge: 50,
        barcode: '7751271006014',
        isDefault: true,
        type: PackagingType.both,
      ),
      const _PackagingDefinition(
        'Gaseosa Inca Kola 500ml',
        'Paquete x12',
        12,
        price: 2600,
      ),
      const _PackagingDefinition(
        'Ron Cartavio 750ml',
        'Unidad',
        1,
        price: 2800,
        barcode: '7751271007011',
        isDefault: true,
        type: PackagingType.both,
      ),
      const _PackagingDefinition(
        'Gaseosa Guaraná 1.5L',
        'Unidad',
        1,
        price: 450,
        chilledSurcharge: 100,
        barcode: '7751271008018',
        isDefault: true,
        type: PackagingType.both,
      ),
      const _PackagingDefinition(
        'Cerveza Pilsen 305ml',
        'Unidad',
        1,
        price: 300,
        chilledSurcharge: 50,
        barcode: '7750182009015',
        isDefault: true,
        type: PackagingType.both,
      ),
      const _PackagingDefinition(
        'Agua San Luis 2.5L',
        'Unidad',
        1,
        price: 350,
        barcode: '7751271010011',
        isDefault: true,
        type: PackagingType.both,
      ),
      const _PackagingDefinition(
        'Agua San Luis 2.5L',
        'Paquete x6',
        6,
        price: 1900,
      ),
      // The returnables' factor-1 packaging: its price is the deposit (BR-30,
      // INV-07). No barcode — an empty bottle does not carry one.
      const _PackagingDefinition(
        'Botella 650ml retornable',
        'Unidad',
        1,
        price: 200,
        isDefault: true,
      ),
      const _PackagingDefinition(
        'Jaba plástica x12',
        'Unidad',
        1,
        price: 800,
        isDefault: true,
      ),
    ];

    final ids = <String, String>{};
    for (final definition in definitions) {
      final row = await database
          .into(database.packagingsTable)
          .insertReturning(
            PackagingsTableCompanion.insert(
              productId: products[definition.productName]!,
              name: definition.name,
              factor: definition.factor,
              barcode: Value(definition.barcode),
              price: Value(definition.price),
              chilledSurcharge: Value(definition.chilledSurcharge),
              type: definition.type,
              isDefault: Value(definition.isDefault),
              createdAt: now,
              updatedAt: now,
            ),
          );
      ids['${definition.productName}|${definition.name}'] = row.id;
    }
    return ids;
  }

  static Future<void> _seedReturnableLinks(
    AppDatabase database,
    int now,
    Map<String, String> products,
    Map<String, String> packagings,
  ) async {
    // A crate of twelve implies twelve bottles **and** one crate (BR-31). That is
    // why this is a bridge table and not a column.
    final links = <({String packagingKey, String returnable, int quantity})>[
      (
        packagingKey: 'Cerveza Pilsen 650ml retornable|Unidad',
        returnable: 'Botella 650ml retornable',
        quantity: 1,
      ),
      (
        packagingKey: 'Cerveza Pilsen 650ml retornable|Jaba x12',
        returnable: 'Botella 650ml retornable',
        quantity: 12,
      ),
      (
        packagingKey: 'Cerveza Pilsen 650ml retornable|Jaba x12',
        returnable: 'Jaba plástica x12',
        quantity: 1,
      ),
      (
        packagingKey: 'Cerveza Cusqueña 620ml retornable|Unidad',
        returnable: 'Botella 650ml retornable',
        quantity: 1,
      ),
      (
        packagingKey: 'Cerveza Cusqueña 620ml retornable|Jaba x12',
        returnable: 'Botella 650ml retornable',
        quantity: 12,
      ),
      (
        packagingKey: 'Cerveza Cusqueña 620ml retornable|Jaba x12',
        returnable: 'Jaba plástica x12',
        quantity: 1,
      ),
    ];

    await database.batch((batch) {
      batch.insertAll(database.packagingReturnablesTable, [
        for (final link in links)
          PackagingReturnablesTableCompanion.insert(
            packagingId: packagings[link.packagingKey]!,
            returnableProductId: products[link.returnable]!,
            quantity: link.quantity,
            createdAt: now,
            updatedAt: now,
          ),
      ]);
    });
  }

  static Future<void> _seedCustomers(AppDatabase database, int now) async {
    // Never real people's names, not even common ones.
    await database.batch((batch) {
      batch.insertAll(database.customersTable, [
        CustomersTableCompanion.insert(
          name: 'Cliente Uno',
          tabEnabled: const Value(true),
          creditLimit: const Value(20000),
          createdAt: now,
          updatedAt: now,
        ),
        // Over the limit on purpose, so the warning of BR-82 has a case. It warns,
        // it does not block: she knows her customers better than the system does.
        CustomersTableCompanion.insert(
          name: 'Cliente Dos',
          tabEnabled: const Value(true),
          creditLimit: const Value(10000),
          createdAt: now,
          updatedAt: now,
        ),
        CustomersTableCompanion.insert(
          name: 'Cliente Tres',
          createdAt: now,
          updatedAt: now,
        ),
      ]);
    });
  }

  /// What two customers already owed — `03-test-data.md`, "Customers" — as
  /// BR-84 records it, through the writer the app uses, so INV-22 holds.
  static Future<void> _seedTabs(
    AppDatabase database,
    Clock clock,
    int now,
  ) async {
    const owed = {'Cliente Uno': 4500, 'Cliente Dos': 12000};
    final tab = TabLocalDataSource(
      database,
      clock,
      OutboxWriter(database, clock),
    );
    final admin = await (database.select(
      database.usersTable,
    )..where((u) => u.role.equals('admin'))).getSingle();
    final customers = await database.select(database.customersTable).get();
    await database.transaction(() async {
      for (final customer in customers) {
        final amount = owed[customer.name];
        if (amount == null) continue;
        await tab.recordCharge(
          customerId: customer.id,
          amount: amount,
          userId: admin.id,
          occurredAt: now,
          notes: 'Del cuaderno',
        );
      }
    });
  }

  static Future<void> _seedSuppliers(AppDatabase database, int now) async {
    await database.batch((batch) {
      batch.insertAll(database.suppliersTable, [
        SuppliersTableCompanion.insert(
          name: 'Distribuidora Demo SAC',
          ruc: const Value('20000000001'),
          createdAt: now,
          updatedAt: now,
        ),
        // Exists to keep the nullable RUC path exercised.
        SuppliersTableCompanion.insert(
          name: 'Proveedor Sin RUC',
          createdAt: now,
          updatedAt: now,
        ),
      ]);
    });
  }

  static Future<void> _seedOpeningStock(
    AppDatabase database,
    Clock clock,
    int now,
    Map<String, String> products,
  ) async {
    // `opening_stock` has a type of its own rather than being an `adjustment`, so
    // the first count is never confused with a later correction.
    const quantities = <String, int>{
      'Cerveza Pilsen 650ml retornable': 96,
      'Cerveza Pilsen 355ml lata': 72,
      'Cerveza Cusqueña 620ml retornable': 48,
      'Agua Cielo 625ml': 60,
      'Gaseosa Kola Real 3L': 24,
      'Gaseosa Inca Kola 500ml': 48,
      'Ron Cartavio 750ml': 12,
      // Below its reorder level of 24 — the restocking panel needs a case.
      'Gaseosa Guaraná 1.5L': 8,
      // Zero stock, so it is left without a movement at all.
      'Cerveza Pilsen 305ml': 0,
      'Agua San Luis 2.5L': 18,
      'Botella 650ml retornable': 240,
      'Jaba plástica x12': 20,
    };

    // The real outbox: a demo database is a working database, and its
    // opening stock reaches the outbox like any other movement (ADR-0029).
    final inventory = InventoryLocalDataSource(
      database,
      clock,
      OutboxWriter(database, clock),
    );
    for (final entry in quantities.entries) {
      if (entry.value == 0) continue;
      await inventory.recordMovement(
        productId: products[entry.key]!,
        type: 'opening_stock',
        baseQuantity: entry.value,
        occurredAt: now,
      );
    }
  }

  static Future<Map<String, String>> _productIdsByName(
    AppDatabase database,
  ) async {
    final rows = await database.select(database.productsTable).get();
    return {for (final row in rows) row.name: row.id};
  }
}

class _ProductDefinition {
  const _ProductDefinition(
    this.name,
    this.category, {
    this.isChillable = false,
    this.isReturnable = false,
    this.isActive = true,
    this.reorderLevel = 0,
  });

  final String name;
  final String category;
  final bool isChillable;
  final bool isReturnable;
  final bool isActive;
  final int reorderLevel;
}

class _PackagingDefinition {
  const _PackagingDefinition(
    this.productName,
    this.name,
    this.factor, {
    this.price,
    this.chilledSurcharge,
    this.barcode,
    this.isDefault = false,
    this.type = PackagingType.sale,
  });

  final String productName;
  final String name;
  final int factor;
  final int? price;
  final int? chilledSurcharge;
  final String? barcode;
  final bool isDefault;
  final PackagingType type;
}

/// A clock stopped at the moment the data is dated at.
class _DatedClock implements Clock {
  const _DatedClock(this.at);

  final DateTime at;

  @override
  DateTime now() => at;
}
