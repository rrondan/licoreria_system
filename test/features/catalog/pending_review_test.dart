import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/user.dart';
import 'package:licoreria_system/core/auth/user_role.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/database/seeds/demo_seed.dart';
import 'package:licoreria_system/core/datasources/boleta_local_data_source.dart';
import 'package:licoreria_system/core/datasources/cash_session_local_data_source.dart';
import 'package:licoreria_system/core/datasources/inventory_local_data_source.dart';
import 'package:licoreria_system/core/datasources/tab_local_data_source.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/cash/data/datasources/cash_local_data_source.dart';
import 'package:licoreria_system/features/cash/data/repositories/cash_repository_impl.dart';
import 'package:licoreria_system/features/cash/domain/usecases/open_cash_session_usecase.dart';
import 'package:licoreria_system/features/catalog/data/datasources/catalog_local_data_source.dart';
import 'package:licoreria_system/features/catalog/data/repositories/catalog_repository_impl.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product_with_packagings.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/quick_add_product_usecase.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/record_stock_exit_usecase.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/record_stocktake_usecase.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/save_product_usecase.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/set_packaging_active_usecase.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/set_product_active_usecase.dart';
import 'package:licoreria_system/features/catalog/presentation/bloc/catalog_bloc.dart';
import 'package:licoreria_system/features/sales/data/datasources/sales_local_data_source.dart';
import 'package:licoreria_system/features/sales/data/repositories/sales_repository_impl.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';
import 'package:licoreria_system/features/sales/domain/usecases/record_sale_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/catalog_fixtures.dart';
import '../../support/fake_clock.dart';
import '../../support/printing_mocks.dart';
import '../../support/test_database.dart';

/// BR-114 end to end, against a real database: what reviews a product the
/// assistant created, and what does not. It spans the catalog and a sale, so it
/// mirrors no one file of `lib/`.
///
/// The catalog BLoC is opened once per test and never asked to reload: what it
/// shows afterwards is what the database's own stream delivered.
void main() {
  const barcode = '7750000000017';
  const boxBarcode = '7750000000024';

  late AppDatabase db;
  late FakeClock clock;
  late CurrentUser admin;
  late CurrentUser assistant;
  late CatalogRepositoryImpl repository;
  late SaveProductUseCase save;
  late SetProductActiveUseCase setProductActive;
  late SetPackagingActiveUseCase setPackagingActive;
  late QuickAddProductUseCase adminQuickAdd;
  late CatalogBloc bloc;
  late String productId;
  late String otherId;

  T done<T>(Result<T, AppError> result) => switch (result) {
    Success(:final data) => data,
    Error(:final error) => fail('${error.code}: ${error.message}'),
  };

  Future<void> until(bool Function(CatalogState state) reached) async {
    if (reached(bloc.state)) return;
    await bloc.stream.firstWhere(reached).timeout(const Duration(seconds: 5));
  }

  ProductWithPackagings entry([String? id]) => bloc.state.allProducts
      .singleWhere((e) => e.product.id == (id ?? productId));

  /// Whether the "Por revisar" filter, which is selected, lists the product.
  bool isListed() =>
      bloc.state.visibleProducts.any((e) => e.product.id == productId);

  Future<bool> isMarked() async => (await (db.select(
    db.productsTable,
  )..where((row) => row.id.equals(productId))).getSingle()).pendingReview;

  Future<ProductWithPackagings> createPending(String name, String code) async {
    final asAssistant = SaveProductUseCase(repository, assistant);
    final category = (await db.select(db.categoriesTable).get()).first;
    return done(
      await QuickAddProductUseCase(repository, asAssistant, assistant)(
        QuickAddProductParams(
          barcode: code,
          name: name,
          categoryId: category.id,
          price: 500,
          isChillable: false,
        ),
      ),
    );
  }

  setUp(() async {
    db = openTestDatabase();
    await DemoSeed.apply(db);
    clock = FakeClock();
    final rows = await db.select(db.usersTable).get();
    CurrentUser signedIn(UserRole role) {
      final row = rows.singleWhere((u) => u.role == role.name);
      return CurrentUser()..signIn(
        User(
          id: row.id,
          name: row.name,
          role: role,
          isActive: row.isActive,
          createdAt: row.createdAt,
          updatedAt: row.updatedAt,
          deletedAt: row.deletedAt,
        ),
      );
    }

    admin = signedIn(UserRole.admin);
    assistant = signedIn(UserRole.assistant);
    repository = CatalogRepositoryImpl(
      CatalogLocalDataSource(
        db,
        clock,
        OutboxWriter(db, clock),
        InventoryLocalDataSource(db, clock, OutboxWriter(db, clock)),
        CashSessionLocalDataSource(db, clock, OutboxWriter(db, clock)),
      ),
    );
    save = SaveProductUseCase(repository, admin);
    setProductActive = SetProductActiveUseCase(repository, admin);
    setPackagingActive = SetPackagingActiveUseCase(repository, admin);
    adminQuickAdd = QuickAddProductUseCase(repository, save, admin);

    productId = (await createPending('Ron nuevo', barcode)).product.id;
    otherId = (await createPending('Vino nuevo', '')).product.id;

    bloc = CatalogBloc(
      repository,
      setProductActive,
      RecordStocktakeUseCase(repository, admin),
      RecordStockExitUseCase(repository, admin),
    )..add(const CatalogEvent.opened());
    await until((state) => state.allProducts.isNotEmpty);
    bloc.add(const CatalogEvent.filterSelected(CatalogFilter.pendingReview()));
    await until(
      (state) => state.currentFilter == const CatalogFilter.pendingReview(),
    );
    expect(isListed(), isTrue);
  });

  tearDown(() async {
    await bloc.close();
    await admin.dispose();
    await assistant.dispose();
    await db.close();
  });

  /// Saves the product as it is, and waits for the write to reach the screen.
  Future<void> saveForm() async {
    final current = entry();
    // A later stamp than any write before it, so the wait below is for this one.
    clock.current = clock.current.add(const Duration(seconds: 1));
    done(
      await save(
        SaveProductParams(
          product: current.product,
          isNew: false,
          packagings: current.packagings,
          returnableLinksByPackagingId: const {},
        ),
      ),
    );
    await until(
      (_) => entry().product.updatedAt == clock.now().millisecondsSinceEpoch,
    );
  }

  Future<void> deactivate() async {
    done(
      await setProductActive(
        SetProductActiveParams(productId: productId, isActive: false),
      ),
    );
    await until((_) => !entry().product.isActive);
  }

  Future<void> reactivate() async {
    done(
      await setProductActive(
        SetProductActiveParams(productId: productId, isActive: true),
      ),
    );
    await until((_) => entry().product.isActive);
  }

  /// A second packaging, written straight to the table: saving the form to add
  /// it would review the product.
  Future<String> addBox() async {
    await db
        .into(db.packagingsTable)
        .insert(
          buildPackaging(
            id: 'pack-box',
            productId: productId,
            name: 'Caja x6',
            factor: 6,
            barcode: boxBarcode,
            price: 2800,
            chilledSurcharge: null,
            isDefault: false,
          ).toInsertable(),
        );
    await until((_) => entry().packagings.length == 2);
    return 'pack-box';
  }

  bool isBoxActive() =>
      entry().packagings.singleWhere((p) => p.id == 'pack-box').isActive;

  test('BR-114: saving the form unchanged should take the product out of the '
      'filter and lower the count', () async {
    // Arrange
    const filter = CatalogFilter.pendingReview();
    expect(bloc.state.countFor(filter), 2);

    // Act
    await saveForm();

    // Assert
    expect(await isMarked(), isFalse);
    expect(isListed(), isFalse);
    expect(bloc.state.countFor(filter), 1);
    expect(bloc.state.visibleProducts.single.product.id, otherId);
    expect(bloc.state.currentFilter, filter);
  });

  test('BR-114: selling it should not review it', () async {
    // Arrange
    final outbox = OutboxWriter(db, clock);
    final sessions = CashSessionLocalDataSource(db, clock, outbox);
    final sales = SalesRepositoryImpl(
      SalesLocalDataSource(
        db,
        clock,
        outbox,
        InventoryLocalDataSource(db, clock, outbox),
        sessions,
        BoletaLocalDataSource(db),
        TabLocalDataSource(db, clock, outbox),
      ),
    );
    final cash = CashRepositoryImpl(
      CashLocalDataSource(
        db,
        clock,
        outbox,
        sessions,
        BoletaLocalDataSource(db),
      ),
    );
    final printing = MockReceiptPrinting();
    when(() => printing.printSale(any(), change: any(named: 'change')))
        .thenAnswer((_) async {});
    done(
      await OpenCashSessionUseCase(cash, admin)(
        const OpenCashSessionParams(openingFloat: 10000),
      ),
    );
    final packaging = (await sales.watchSellablePackagings().first).singleWhere(
      (p) => p.productId == productId,
    );
    final (cart, _) = const Cart().add(packaging, 1);

    // Act
    done(
      await RecordSaleUseCase(sales, assistant, printing)(
        RecordSaleParams(
          cart: cart,
          payments: const [
            SalePayment(method: PaymentMethod.cash, amount: 500),
          ],
          change: 0,
        ),
      ),
    );
    await until((_) => entry().product.currentStock == -1);

    // Assert
    expect(await isMarked(), isTrue);
    expect(isListed(), isTrue);
  });

  test('BR-114: deactivating should take it out of the filter and reactivating '
      'bring it back, still unreviewed', () async {
    // Act
    await deactivate();

    // Assert
    expect(await isMarked(), isTrue);
    expect(isListed(), isFalse);

    // Act
    await reactivate();

    // Assert
    expect(await isMarked(), isTrue);
    expect(isListed(), isTrue);
  });

  test('BR-114: reactivating it by its barcode should not review it', () async {
    // Arrange
    await deactivate();

    // Act — the path "Nuevo producto" and "Carga masiva" share.
    done(
      await adminQuickAdd(
        QuickAddProductParams(
          barcode: barcode,
          name: 'Ron nuevo',
          categoryId: entry().product.categoryId,
          price: 500,
          isChillable: false,
        ),
      ),
    );
    await until((_) => entry().product.isActive);

    // Assert
    expect(await isMarked(), isTrue);
    expect(isListed(), isTrue);
  });

  test(
    'BR-114: deactivating and activating a packaging should not review it',
    () async {
      // Arrange
      final box = await addBox();

      Future<void> toggle({required bool isActive}) async {
        done(
          await setPackagingActive(
            SetPackagingActiveParams(packagingId: box, isActive: isActive),
          ),
        );
        await until((_) => isBoxActive() == isActive);
        expect(await isMarked(), isTrue, reason: 'isActive: $isActive');
        expect(isListed(), isTrue, reason: 'isActive: $isActive');
      }

      // Act & Assert
      await toggle(isActive: false);
      await toggle(isActive: true);
    },
  );

  test(
    'BR-114: activating a packaging by its barcode should not review it',
    () async {
      // Arrange
      final box = await addBox();
      done(
        await setPackagingActive(
          SetPackagingActiveParams(packagingId: box, isActive: false),
        ),
      );
      await until((_) => !isBoxActive());

      // Act
      done(
        await adminQuickAdd(
          QuickAddProductParams(
            barcode: boxBarcode,
            name: 'Ron nuevo',
            categoryId: entry().product.categoryId,
            price: 500,
            isChillable: false,
          ),
        ),
      );
      await until((_) => isBoxActive());

      // Assert
      expect(await isMarked(), isTrue);
      expect(isListed(), isTrue);
    },
  );

  test(
    'BR-114: saved while inactive, it should not come back to the filter when '
    'reactivated',
    () async {
      // Arrange
      await deactivate();

      // Act
      await saveForm();
      await reactivate();

      // Assert
      expect(await isMarked(), isFalse);
      expect(isListed(), isFalse);
    },
  );
}
