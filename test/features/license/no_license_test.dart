import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/database/seeds/demo_seed.dart';
import 'package:licoreria_system/core/datasources/boleta_local_data_source.dart';
import 'package:licoreria_system/core/datasources/cash_session_local_data_source.dart';
import 'package:licoreria_system/core/datasources/inventory_local_data_source.dart';
import 'package:licoreria_system/core/datasources/tab_local_data_source.dart';
import 'package:licoreria_system/core/inventory/stock_exit_type.dart';
import 'package:licoreria_system/core/license/license_status.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/features/catalog/data/datasources/catalog_local_data_source.dart';
import 'package:licoreria_system/features/catalog/data/repositories/catalog_repository_impl.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/record_stock_exit_usecase.dart';
import 'package:licoreria_system/features/customers/data/datasources/customers_local_data_source.dart';
import 'package:licoreria_system/features/customers/data/repositories/customers_repository_impl.dart';
import 'package:licoreria_system/features/customers/domain/usecases/record_tab_payment_usecase.dart';
import 'package:licoreria_system/features/sales/data/datasources/sales_local_data_source.dart';
import 'package:licoreria_system/features/sales/data/repositories/sales_repository_impl.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';
import 'package:licoreria_system/features/sales/domain/entities/sellable_packaging.dart';
import 'package:licoreria_system/features/sales/domain/usecases/record_sale_usecase.dart';

import '../../support/cash_fixtures.dart';
import '../../support/fake_clock.dart';
import '../../support/license_mocks.dart';
import '../../support/printing_mocks.dart';
import '../../support/sales_fixtures.dart';
import '../../support/test_database.dart';
import '../../support/user_fixtures.dart';

/// What stops with no license, and what does not (BR-128), over a real
/// database with today's session open.
void main() {
  late AppDatabase db;
  late FakeLicensing licensing;
  late RecordSaleUseCase recordSale;
  late RecordStockExitUseCase recordExit;
  late RecordTabPaymentUseCase payTab;
  late SellablePackaging packaging;

  /// Every row of every table, the outbox included.
  Future<Map<String, Object>> everything() async => {
    for (final table in db.allTables)
      table.actualTableName: [
        for (final row
            in await db
                .customSelect(
                  'SELECT * FROM ${table.actualTableName} ORDER BY 1',
                )
                .get())
          row.data,
      ],
  };

  setUp(() async {
    db = openTestDatabase();
    addTearDown(db.close);
    await DemoSeed.apply(db);
    await insertTestUser(db);
    await openSalesSession(db);
    final clock = FakeClock();
    final outbox = OutboxWriter(db, clock);
    final sessions = CashSessionLocalDataSource(db, clock, outbox);
    final inventory = InventoryLocalDataSource(db, clock, outbox);
    final tab = TabLocalDataSource(db, clock, outbox);
    final sales = SalesRepositoryImpl(
      SalesLocalDataSource(
        db,
        clock,
        outbox,
        inventory,
        sessions,
        BoletaLocalDataSource(db),
        tab,
      ),
    );
    final admin = signedInAdmin();
    licensing = FakeLicensing(const LicenseStatus.none());
    recordSale = RecordSaleUseCase(
      sales,
      admin,
      MockReceiptPrinting(),
      licensing,
    );
    recordExit = RecordStockExitUseCase(
      CatalogRepositoryImpl(
        CatalogLocalDataSource(db, clock, outbox, inventory, sessions),
      ),
      admin,
      licensing,
    );
    payTab = RecordTabPaymentUseCase(
      CustomersRepositoryImpl(
        CustomersLocalDataSource(db, clock, tab, sessions),
      ),
      admin,
    );
    packaging = (await sales.watchSellablePackagings().first).firstWhere(
      (p) => p.productName == 'Agua Cielo 625ml' && p.factor == 1,
    );
  });

  RecordStockExitParams exit({required int? amount}) => RecordStockExitParams(
    productId: packaging.productId,
    type: StockExitType.externalWithdrawal,
    units: 1,
    reason: 'Para el vecino',
    amount: amount,
  );

  test('BR-128, BR-21: a sale and a paid exit should be refused, and no table '
      'change', () async {
    // Arrange
    final (cart, _) = const Cart().add(packaging, 1);
    final before = await everything();

    // Act
    final sale = await recordSale(
      RecordSaleParams(
        cart: cart,
        payments: [SalePayment(method: PaymentMethod.cash, amount: cart.total)],
        change: 0,
      ),
    );
    final paidExit = await recordExit(exit(amount: 500));

    // Assert
    expect(sale.errorOrNull?.code, 'BR-128');
    expect(paidExit.errorOrNull?.code, 'BR-128');
    expect(await everything(), before);
  });

  test('BR-128, BR-63: with the amount empty the exit should be '
      'recorded', () async {
    final result = await recordExit(exit(amount: null));

    expect(result.errorOrNull, isNull);
    expect(await db.select(db.cashMovementsTable).get(), isEmpty);
  });

  test('BR-128, BR-83: a tab payment should be recorded', () async {
    // Arrange — somebody who owes from before.
    final owed = (await db.select(db.tabMovementsTable).get()).first;

    // Act
    final result = await payTab(
      RecordTabPaymentParams(
        customerId: owed.customerId,
        amount: 100,
        method: PaymentMethod.cash,
      ),
    );

    // Assert
    expect(result.errorOrNull, isNull);
    expect(await db.select(db.cashMovementsTable).get(), hasLength(1));
  });
}
