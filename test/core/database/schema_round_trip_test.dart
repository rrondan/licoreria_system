import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/database/app_database.dart';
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

import '../../support/test_database.dart';

/// **One round-trip per table** — the Phase 0 exit criterion of `roadmap.md`.
///
/// Build the row, insert it, read it back, compare by structural equality. It looks
/// like a test of drift, and it is not: it is the direct verification that the root
/// `build.yaml` is doing its job.
///
/// `@UseRowClass(..., generateInsertable: true)` produces an insertable that maps
/// **no columns at all** when `drift_dev` runs before `freezed`, because drift then
/// analyses a Freezed class whose getters do not exist yet and concludes it has no
/// fields. The build only *warns*. The failure surfaces later, as an
/// `InvalidDataException` in front of the shopkeeper. `build.yaml` fixes the order,
/// and this file is what notices if it is ever deleted — deleting it produces a
/// warning, not a compile error, so nothing else would.
///
/// It also catches what the `required`-on-every-field convention cannot: a **column
/// with no field on the entity at all**. That column would be dropped in silence,
/// and only a value going in and not coming out reveals it.
///
/// Every field is given a distinctive value for the same reason. A row of zeroes and
/// empty strings round-trips perfectly through a mapping that swapped two columns.
void main() {
  late AppDatabase db;

  // Two users exist before every test, because since v3 a sale, a session, a
  // cash movement and a purchase all name who made them, and foreign keys are on.
  setUp(() async {
    db = openTestDatabase();
    await _insertUsers(db);
  });
  tearDown(() => db.close());

  // Timestamps are epoch milliseconds UTC. Distinct values so that a mapper
  // confusing created_at with updated_at fails rather than passes.
  const createdAt = 1_755_200_000_000;
  const updatedAt = 1_755_300_000_000;
  const occurredAt = 1_755_400_000_000;

  group('catalog tables, which use @UseRowClass over a Freezed entity', () {
    test('categories should round-trip every column', () async {
      // Arrange
      const category = Category(
        id: 'cat-1',
        name: 'Cerveza',
        sortOrder: 3,
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: null,
      );

      // Act
      await db.into(db.categoriesTable).insert(category.toInsertable());
      final read = await db.select(db.categoriesTable).getSingle();

      // Assert
      expect(read, category);
    });

    test('products should round-trip every column', () async {
      // Arrange
      await _insertCategory(db);
      const product = Product(
        id: 'prod-1',
        name: 'Cerveza Pilsen 650ml retornable',
        categoryId: 'cat-1',
        currentStock: 48,
        reorderLevel: 12,
        averageCost: 310,
        isReturnable: false,
        isChillable: true,
        isActive: true,
        pendingReview: true,
        createdByUserId: 'user-assistant',
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: null,
      );

      // Act
      await db.into(db.productsTable).insert(product.toInsertable());
      final read = await db.select(db.productsTable).getSingle();

      // Assert
      expect(read, product);
    });

    test('products should round-trip a soft-deleted row, so deletedAt is not '
        'silently dropped', () async {
      // Arrange
      await _insertCategory(db);
      const product = Product(
        id: 'prod-deleted',
        name: 'Producto borrado',
        categoryId: 'cat-1',
        currentStock: -3,
        reorderLevel: 0,
        averageCost: 0,
        isReturnable: true,
        isChillable: false,
        isActive: false,
        pendingReview: false,
        createdByUserId: null,
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: 1_755_500_000_000,
      );

      // Act
      await db.into(db.productsTable).insert(product.toInsertable());
      final read = await db.select(db.productsTable).getSingle();

      // Assert
      // Negative stock survives too: it means goods left unrecorded, and clamping
      // it at the persistence layer would erase the signal (BR-23).
      expect(read, product);
      expect(read.currentStock, -3);
    });

    test('packagings should round-trip every column, enum and nullables '
        'included', () async {
      // Arrange
      await _insertCategory(db);
      await _insertProduct(db);
      const packaging = Packaging(
        id: 'pack-1',
        productId: 'prod-1',
        name: 'Jaba x12',
        factor: 12,
        barcode: '7501234567890',
        price: 4500,
        chilledSurcharge: 500,
        type: PackagingType.both,
        isDefault: true,
        isActive: true,
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: null,
      );

      // Act
      await db.into(db.packagingsTable).insert(packaging.toInsertable());
      final read = await db.select(db.packagingsTable).getSingle();

      // Assert
      expect(read, packaging);
      expect(read.type, PackagingType.both);
    });

    test('packagings should round-trip its three nullables as null', () async {
      // Arrange
      await _insertCategory(db);
      await _insertProduct(db);
      const packaging = Packaging(
        id: 'pack-null',
        productId: 'prod-1',
        name: 'Caja x24',
        factor: 24,
        // No barcode: most shrink-wrapped packs carry none (BR-03).
        barcode: null,
        // Purchase-only, so INV-09 allows a null price.
        price: null,
        chilledSurcharge: null,
        type: PackagingType.purchase,
        isDefault: false,
        isActive: true,
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: null,
      );

      // Act
      await db.into(db.packagingsTable).insert(packaging.toInsertable());
      final read = await db.select(db.packagingsTable).getSingle();

      // Assert
      // A nullable field that arrived as a non-null default would pass a
      // non-null test and fail this one.
      expect(read, packaging);
      expect(read.barcode, isNull);
      expect(read.price, isNull);
      expect(read.chilledSurcharge, isNull);
    });

    test('packaging_returnables should round-trip every column', () async {
      // Arrange
      await _insertCategory(db);
      await _insertProduct(db);
      await _insertPackaging(db);
      await _insertReturnableProduct(db);
      const link = PackagingReturnable(
        id: 'pr-1',
        packagingId: 'pack-1',
        returnableProductId: 'prod-returnable',
        quantity: 12,
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: null,
      );

      // Act
      await db.into(db.packagingReturnablesTable).insert(link.toInsertable());
      final read = await db.select(db.packagingReturnablesTable).getSingle();

      // Assert
      // `@UseRowClass` since 2026-08-16 — Phase 1 needed this table read and
      // written through the repository for the first time.
      expect(read, link);
    });
  });

  group('users table', () {
    test(
      'users should round-trip every column, recovery pair included',
      () async {
        // Arrange
        const user = UsersTableData(
          id: 'user-former',
          name: 'Ex ayudante',
          role: 'assistant',
          pinHash: 'pbkdf2-sha256\$120000\$Zm9ybWVy',
          pinSalt: 'c2FsdC1mb3JtZXI=',
          recoveryHash: null,
          recoverySalt: null,
          isActive: false,
          failedPinAttempts: 6,
          pinLockedUntil: 1_765_000_060_000,
          createdAt: createdAt,
          updatedAt: updatedAt,
          deletedAt: 1_755_500_000_000,
        );

        // Act
        await db.into(db.usersTable).insert(user);
        final read = await (db.select(
          db.usersTable,
        )..where((u) => u.id.isIn(['user-former', 'user-admin']))).get();

        // Assert
        // The administrator from setUp carries the recovery pair; the former
        // assistant carries nulls there and a soft-deleted timestamp.
        expect(read.singleWhere((u) => u.id == 'user-former'), user);
        final admin = read.singleWhere((u) => u.id == 'user-admin');
        expect(admin.recoveryHash, isNotNull);
        expect(admin.recoverySalt, isNotNull);
      },
    );
  });

  group('configuration tables', () {
    test('store should round-trip every column', () async {
      // Arrange
      const store = StoreTableData(
        id: 'store',
        tradeName: 'Licorería Demo',
        ruc: '00000000000',
        address: 'Av. Ficticia 123, Cusco',
        phone: '999999999',
        nrusCategory: '2',
        cutoffHour: 300,
        discountEnabled: false,
        receiptFooter: 'Documento sin valor tributario',
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: null,
      );

      // Act
      await db.into(db.storeTable).insert(store);
      final read = await db.select(db.storeTable).getSingle();

      // Assert
      expect(read, store);
    });

    test('parameters should round-trip every column', () async {
      // Arrange
      const parameter = ParametersTableData(
        key: 'custom_threshold',
        value: 123456,
        description: 'Un parámetro de prueba',
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: null,
      );

      // Act
      await db.into(db.parametersTable).insert(parameter);
      final read = await (db.select(
        db.parametersTable,
      )..where((t) => t.key.equals('custom_threshold'))).getSingle();

      // Assert
      expect(read, parameter);
    });
  });

  group('supplier and purchase tables', () {
    test('suppliers should round-trip every column', () async {
      // Arrange
      const supplier = Supplier(
        id: 'sup-1',
        name: 'Distribuidora Demo SAC',
        ruc: '20000000001',
        phone: '999888777',
        notes: 'Entrega los martes',
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: null,
      );

      // Act
      await db.into(db.suppliersTable).insert(supplier.toInsertable());
      final read = await db.select(db.suppliersTable).getSingle();

      // Assert
      expect(read, supplier);
    });

    test('purchases should round-trip every column', () async {
      // Arrange
      await _insertSupplier(db);
      const purchase = PurchasesTableData(
        id: 'pur-1',
        supplierId: 'sup-1',
        occurredAt: occurredAt,
        documentType: 'boleta',
        documentNumber: '001-000123',
        total: 125000,
        notes: 'Compra de prueba',
        userId: 'user-assistant',
        authorizedByUserId: 'user-admin',
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: null,
      );

      // Act
      await db.into(db.purchasesTable).insert(purchase);
      final read = await db.select(db.purchasesTable).getSingle();

      // Assert
      expect(read, purchase);
    });

    test('purchase_lines should round-trip every column', () async {
      // Arrange
      await _insertCategory(db);
      await _insertProduct(db);
      await _insertPackaging(db);
      await _insertSupplier(db);
      await _insertPurchase(db);
      const line = PurchaseLinesTableData(
        id: 'pl-1',
        purchaseId: 'pur-1',
        productId: 'prod-1',
        packagingId: 'pack-1',
        packagingQuantity: 5,
        appliedFactor: 12,
        baseQuantity: 60,
        baseUnitCost: 290,
        subtotal: 17400,
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: null,
      );

      // Act
      await db.into(db.purchaseLinesTable).insert(line);
      final read = await db.select(db.purchaseLinesTable).getSingle();

      // Assert
      expect(read, line);
    });
  });

  group('sale tables', () {
    test('sales should round-trip every column', () async {
      // Arrange
      await _insertCashSession(db);
      await _insertCustomer(db);
      const sale = SalesTableData(
        id: 'sale-1',
        receiptNumber: 1042,
        cashSessionId: 'sess-1',
        occurredAt: occurredAt,
        subtotal: 8700,
        discount: 0,
        total: 8700,
        customerId: 'cust-1',
        issuedDocument: 'boleta',
        documentSeries: 'B001',
        documentNumber: '0000042',
        customerIdNumber: '12345678',
        status: 'completed',
        voidReason: null,
        voidedAt: null,
        userId: 'user-assistant',
        voidedByUserId: null,
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: null,
      );

      // Act
      await db.into(db.salesTable).insert(sale);
      final read = await db.select(db.salesTable).getSingle();

      // Assert
      expect(read, sale);
    });

    test('sale_lines should round-trip every snapshot column', () async {
      // Arrange
      await _insertCategory(db);
      await _insertProduct(db);
      await _insertPackaging(db);
      await _insertCashSession(db);
      await _insertSale(db);
      const line = SaleLinesTableData(
        id: 'sl-1',
        saleId: 'sale-1',
        productId: 'prod-1',
        packagingId: 'pack-1',
        productName: 'Cerveza Pilsen 650ml retornable',
        packagingName: 'Jaba x12',
        factor: 12,
        packagingQuantity: 1,
        baseQuantity: 12,
        unitPrice: 4500,
        isChilled: true,
        appliedChilledSurcharge: 500,
        subtotal: 5000,
        baseUnitCost: 310,
        isReturnableLine: false,
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: null,
      );

      // Act
      await db.into(db.saleLinesTable).insert(line);
      final read = await db.select(db.saleLinesTable).getSingle();

      // Assert
      // These are the columns every historical report reads. A snapshot that does
      // not survive a round-trip is a report that silently changes when a price
      // does.
      expect(read, line);
    });

    test('sale_payments should round-trip every column', () async {
      // Arrange
      await _insertCashSession(db);
      await _insertSale(db);
      const payment = SalePaymentsTableData(
        id: 'sp-1',
        saleId: 'sale-1',
        method: 'yape',
        amount: 8700,
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: null,
      );

      // Act
      await db.into(db.salePaymentsTable).insert(payment);
      final read = await db.select(db.salePaymentsTable).getSingle();

      // Assert
      expect(read, payment);
    });
  });

  group('cash tables', () {
    test(
      'cash_sessions should round-trip every column of a closed session',
      () async {
        // Arrange
        const session = CashSession(
          id: 'sess-closed',
          openedAt: occurredAt,
          openingFloat: 10000,
          closedAt: 1_755_500_000_000,
          expectedAmount: 45300,
          countedAmount: 45000,
          variance: -300,
          status: CashSessionStatus.closed,
          notes: 'Faltaron 3 soles',
          consolidatedBoletaSeries: 'B001',
          consolidatedBoletaNumber: '0000099',
          consolidatedBoletaAmount: 32000,
          consolidatedBoletaThreshold: 500,
          openedByUserId: 'user-assistant',
          closedByUserId: 'user-admin',
          createdAt: createdAt,
          updatedAt: updatedAt,
          deletedAt: null,
        );

        // Act
        await db.into(db.cashSessionsTable).insert(session.toInsertable());
        final read = await db.select(db.cashSessionsTable).getSingle();

        // Assert
        // A negative variance survives: it is recorded, not corrected (BR-72).
        expect(read, session);
        expect(read.variance, -300);
      },
    );

    test('cash_movements should round-trip every column', () async {
      // Arrange
      await _insertCashSession(db);
      const movement = CashMovement(
        id: 'cm-1',
        cashSessionId: 'sess-1',
        type: CashMovementType.withdrawal,
        amount: -5000,
        saleId: null,
        reason: 'Pago al proveedor',
        occurredAt: occurredAt,
        userId: 'user-assistant',
        tabMovementId: null,
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: null,
      );

      // Act
      await db.into(db.cashMovementsTable).insert(movement.toInsertable());
      final read = await db.select(db.cashMovementsTable).getSingle();

      // Assert
      expect(read, movement);
      expect(read.amount, -5000);
    });
  });

  group('customer and tab tables', () {
    test('customers should round-trip every column', () async {
      // Arrange
      const customer = Customer(
        id: 'cust-2',
        name: 'Cliente Dos',
        idNumber: '87654321',
        phone: '911222333',
        tabEnabled: true,
        creditLimit: 10000,
        tabBalance: 12000,
        notes: 'Sobre el límite, a propósito',
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: null,
      );

      // Act
      await db.into(db.customersTable).insert(customer.toInsertable());
      final read = await db.select(db.customersTable).getSingle();

      // Assert
      expect(read, customer);
    });

    test('tab_movements should round-trip every column', () async {
      // Arrange
      await _insertCustomer(db);
      await _insertCashSession(db);
      const movement = TabMovementsTableData(
        id: 'tm-1',
        customerId: 'cust-1',
        type: 'payment',
        amount: 4500,
        saleId: null,
        occurredAt: occurredAt,
        notes: 'Fiado del martes',
        method: 'yape',
        cashSessionId: 'sess-1',
        userId: 'user-assistant',
        voidedAt: updatedAt,
        voidReason: 'Era de otro cliente',
        voidedByUserId: 'user-admin',
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: null,
      );

      // Act
      await db.into(db.tabMovementsTable).insert(movement);
      final read = await db.select(db.tabMovementsTable).getSingle();

      // Assert
      expect(read, movement);
    });

    // BR-83, BR-84: each row breaks one check and keeps the others.
    for (final (what, columns, values) in const [
      (
        'a payment with no method',
        'type, cash_session_id',
        "'payment', 'sess-1'",
      ),
      ('a payment with no session', 'type, method', "'payment', 'cash'"),
      (
        'a charge with a method',
        'type, notes, method',
        "'charge', 'x', 'cash'",
      ),
      ('a charge with no sale and no note', 'type', "'charge'"),
      (
        'a payment made on the tab',
        'type, method, cash_session_id',
        "'payment', 'tab', 'sess-1'",
      ),
      (
        'a void with no reason',
        'type, notes, voided_at, voided_by_user_id',
        "'charge', 'x', 2, 'user-admin'",
      ),
      (
        'a void with no author',
        'type, notes, voided_at, void_reason',
        "'charge', 'x', 2, 'x'",
      ),
    ]) {
      test('tab_movements should reject $what', () async {
        // Arrange
        await _insertCustomer(db);
        await _insertCashSession(db);

        // Act & Assert
        await expectLater(
          db.customStatement(
            'INSERT INTO tab_movements (id, created_at, updated_at, '
            'customer_id, amount, occurred_at, user_id, $columns) VALUES '
            "('tm-1', 1, 1, 'cust-1', 100, 1, 'user-admin', $values)",
          ),
          throwsA(
            isA<SqliteException>().having(
              (e) => e.extendedResultCode,
              'extendedResultCode',
              275, // SQLITE_CONSTRAINT_CHECK
            ),
          ),
        );
      });
    }
  });

  group('inventory table', () {
    test('stock_movements should round-trip every column', () async {
      // Arrange
      await _insertCategory(db);
      await _insertProduct(db);
      await _insertPackaging(db);
      const movement = StockMovementsTableData(
        id: 'sm-1',
        productId: 'prod-1',
        type: 'shrinkage',
        baseQuantity: -2,
        packagingId: 'pack-1',
        packagingQuantity: 1,
        baseUnitCost: 310,
        referenceType: null,
        referenceId: null,
        reason: 'Se rompieron dos botellas',
        occurredAt: occurredAt,
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: null,
      );

      // Act
      await db.into(db.stockMovementsTable).insert(movement);
      final read = await db.select(db.stockMovementsTable).getSingle();

      // Assert
      expect(read, movement);
    });
  });

  group('local infrastructure tables', () {
    test('print_queue should round-trip every column, payload included', () async {
      // Arrange
      final payload = Uint8List.fromList([0x1B, 0x40, 0x0A, 0xFF, 0x00]);
      final job = PrintQueueTableData(
        id: 1,
        type: 'sale_receipt',
        saleId: 'sale-1',
        payload: payload,
        status: 'failed',
        attempts: 3,
        lastError: 'Sin papel',
        createdAt: createdAt,
      );

      // Act
      await db.into(db.printQueueTable).insert(job);
      final read = await db.select(db.printQueueTable).getSingle();

      // Assert
      // drift compares blob columns by content in its generated equality, so the
      // whole-row comparison holds even though `Uint8List ==` is identity in Dart.
      // Asserted separately as well, because if that ever changes the whole-row
      // expectation would start passing for the wrong reason.
      expect(read, job);
      expect(read.payload, orderedEquals(payload));
    });

    test('sync_outbox should round-trip every column', () async {
      // Arrange
      const entry = SyncOutboxTableData(
        id: 1,
        entity: 'sales',
        entityId: 'sale-1',
        operation: 'insert',
        payload: '{"id":"sale-1","total":8700}',
        status: 'pending',
        attempts: 0,
        lastError: null,
        createdAt: createdAt,
        syncedAt: null,
      );

      // Act
      await db.into(db.syncOutboxTable).insert(entry);
      final read = await db.select(db.syncOutboxTable).getSingle();

      // Assert
      // Empty until Phase 6, but exercised from v1 so that the phase that fills it
      // does not discover a broken mapping with real sales on top.
      expect(read, entry);
    });
  });
}

// ---------------------------------------------------------------- Prerequisites
//
// Foreign keys are on, so a row needs its references to exist. These insert the
// minimum, with the same ids the tests above reference.

Future<void> _insertCategory(AppDatabase db) => db
    .into(db.categoriesTable)
    .insert(
      const Category(
        id: 'cat-1',
        name: 'Cerveza',
        sortOrder: 0,
        createdAt: 1,
        updatedAt: 1,
        deletedAt: null,
      ).toInsertable(),
    );

Future<void> _insertProduct(AppDatabase db) => db
    .into(db.productsTable)
    .insert(
      const Product(
        id: 'prod-1',
        name: 'Cerveza Pilsen 650ml retornable',
        categoryId: 'cat-1',
        currentStock: 0,
        reorderLevel: 0,
        averageCost: 0,
        isReturnable: false,
        isChillable: true,
        isActive: true,
        pendingReview: false,
        createdByUserId: null,
        createdAt: 1,
        updatedAt: 1,
        deletedAt: null,
      ).toInsertable(),
    );

Future<void> _insertReturnableProduct(AppDatabase db) => db
    .into(db.productsTable)
    .insert(
      const Product(
        id: 'prod-returnable',
        name: 'Botella 650ml retornable',
        categoryId: 'cat-1',
        currentStock: 0,
        reorderLevel: 0,
        averageCost: 0,
        isReturnable: true,
        isChillable: false,
        isActive: true,
        pendingReview: false,
        createdByUserId: null,
        createdAt: 1,
        updatedAt: 1,
        deletedAt: null,
      ).toInsertable(),
    );

Future<void> _insertPackaging(AppDatabase db) => db
    .into(db.packagingsTable)
    .insert(
      const Packaging(
        id: 'pack-1',
        productId: 'prod-1',
        name: 'Jaba x12',
        factor: 12,
        barcode: null,
        price: 4500,
        chilledSurcharge: null,
        type: PackagingType.sale,
        isDefault: true,
        isActive: true,
        createdAt: 1,
        updatedAt: 1,
        deletedAt: null,
      ).toInsertable(),
    );

Future<void> _insertSupplier(AppDatabase db) => db
    .into(db.suppliersTable)
    .insert(
      const Supplier(
        id: 'sup-1',
        name: 'Distribuidora Demo SAC',
        ruc: null,
        phone: null,
        notes: null,
        createdAt: 1,
        updatedAt: 1,
        deletedAt: null,
      ).toInsertable(),
    );

Future<void> _insertPurchase(AppDatabase db) => db
    .into(db.purchasesTable)
    .insert(
      const PurchasesTableData(
        id: 'pur-1',
        supplierId: 'sup-1',
        occurredAt: 1,
        documentType: null,
        documentNumber: null,
        total: 0,
        notes: null,
        userId: 'user-admin',
        authorizedByUserId: null,
        createdAt: 1,
        updatedAt: 1,
        deletedAt: null,
      ),
    );

Future<void> _insertCashSession(AppDatabase db) => db
    .into(db.cashSessionsTable)
    .insert(
      const CashSession(
        id: 'sess-1',
        openedAt: 1,
        openingFloat: 10000,
        closedAt: null,
        expectedAmount: null,
        countedAmount: null,
        variance: null,
        status: CashSessionStatus.open,
        notes: null,
        consolidatedBoletaSeries: null,
        consolidatedBoletaNumber: null,
        consolidatedBoletaAmount: null,
        consolidatedBoletaThreshold: null,
        openedByUserId: 'user-admin',
        closedByUserId: null,
        createdAt: 1,
        updatedAt: 1,
        deletedAt: null,
      ).toInsertable(),
    );

Future<void> _insertCustomer(AppDatabase db) => db
    .into(db.customersTable)
    .insert(
      const Customer(
        id: 'cust-1',
        name: 'Cliente Uno',
        idNumber: null,
        phone: null,
        tabEnabled: true,
        creditLimit: 20000,
        tabBalance: 0,
        notes: null,
        createdAt: 1,
        updatedAt: 1,
        deletedAt: null,
      ).toInsertable(),
    );

Future<void> _insertSale(AppDatabase db) => db
    .into(db.salesTable)
    .insert(
      const SalesTableData(
        id: 'sale-1',
        receiptNumber: 1,
        cashSessionId: 'sess-1',
        occurredAt: 1,
        subtotal: 0,
        discount: 0,
        total: 0,
        customerId: null,
        issuedDocument: 'none',
        documentSeries: null,
        documentNumber: null,
        customerIdNumber: null,
        status: 'completed',
        voidReason: null,
        voidedAt: null,
        userId: 'user-admin',
        voidedByUserId: null,
        createdAt: 1,
        updatedAt: 1,
        deletedAt: null,
      ),
    );

/// The two users every test starts with: the administrator and the assistant.
///
/// The hashes are placeholders, not real PBKDF2 output — the schema stores text
/// and does not care what produced it.
Future<void> _insertUsers(AppDatabase db) => db.batch(
  (batch) => batch.insertAll(db.usersTable, const [
    UsersTableData(
      id: 'user-admin',
      name: 'Rosa',
      role: 'admin',
      pinHash: 'pbkdf2-sha256\$1\$YWRtaW4=',
      pinSalt: 'c2FsdC1hZG1pbg==',
      recoveryHash: 'pbkdf2-sha256\$1\$cmVjb3Zlcnk=',
      recoverySalt: 'c2FsdC1yZWNvdmVyeQ==',
      isActive: true,
      failedPinAttempts: 0,
      pinLockedUntil: null,
      createdAt: 1,
      updatedAt: 1,
      deletedAt: null,
    ),
    UsersTableData(
      id: 'user-assistant',
      name: 'Luis',
      role: 'assistant',
      pinHash: 'pbkdf2-sha256\$1\$YXNzaXN0YW50',
      pinSalt: 'c2FsdC1hc3Npc3RhbnQ=',
      recoveryHash: null,
      recoverySalt: null,
      isActive: true,
      failedPinAttempts: 0,
      pinLockedUntil: null,
      createdAt: 1,
      updatedAt: 1,
      deletedAt: null,
    ),
  ]),
);
