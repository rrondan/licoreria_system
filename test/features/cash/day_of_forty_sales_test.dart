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
import 'package:licoreria_system/features/cash/domain/entities/cash_movement_type.dart';
import 'package:licoreria_system/features/cash/domain/usecases/close_cash_session_usecase.dart';
import 'package:licoreria_system/features/cash/domain/usecases/open_cash_session_usecase.dart';
import 'package:licoreria_system/features/cash/domain/usecases/record_cash_movement_usecase.dart';
import 'package:licoreria_system/features/customers/data/datasources/customers_local_data_source.dart';
import 'package:licoreria_system/features/customers/data/repositories/customers_repository_impl.dart';
import 'package:licoreria_system/features/customers/domain/usecases/record_tab_payment_usecase.dart';
import 'package:licoreria_system/features/customers/domain/usecases/void_tab_movement_usecase.dart';
import 'package:licoreria_system/features/printing/data/datasources/closing_summary_local_data_source.dart';
import 'package:licoreria_system/features/sales/data/datasources/sales_local_data_source.dart';
import 'package:licoreria_system/features/sales/data/repositories/sales_repository_impl.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';
import 'package:licoreria_system/features/sales/domain/entities/sellable_packaging.dart';
import 'package:licoreria_system/features/sales/domain/usecases/record_sale_usecase.dart';
import 'package:licoreria_system/features/sales/domain/usecases/void_sale_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/fake_clock.dart';
import '../../support/license_mocks.dart';
import '../../support/printing_mocks.dart';
import '../../support/test_database.dart';

/// Exit criterion of Phase 2 (`docs/plan/roadmap.md`): "the cash session
/// balances over a simulated day of 40 sales". It spans sales, customers and
/// cash, so it mirrors no file of `lib/`.
///
/// The demo catalog and the real use cases, repositories and database; only
/// the paper is left out. **Every expected amount is worked out by hand from
/// the prices in `docs/domain/03-test-data.md`**, never taken from the code:
/// comparing the app with itself would balance whatever it did.
void main() {
  late AppDatabase db;
  late FakeClock clock;
  late CurrentUser who;
  late User owner;
  late User assistant;
  late List<SellablePackaging> catalog;
  late Map<String, String> customerIds;

  late CashRepositoryImpl cash;
  late CustomersRepositoryImpl customers;
  late OpenCashSessionUseCase openSession;
  late RecordSaleUseCase recordSale;
  late VoidSaleUseCase voidSale;
  late RecordTabPaymentUseCase payTab;
  late VoidTabMovementUseCase voidTabMovement;
  late RecordCashMovementUseCase recordMovement;
  late CloseCashSessionUseCase closeSession;

  setUp(() async {
    db = openTestDatabase();
    await DemoSeed.apply(db);
    clock = FakeClock();
    final outbox = OutboxWriter(db, clock);
    final sessions = CashSessionLocalDataSource(db, clock, outbox);
    final tab = TabLocalDataSource(db, clock, outbox);
    final sales = SalesRepositoryImpl(
      SalesLocalDataSource(
        db,
        clock,
        outbox,
        InventoryLocalDataSource(db, clock, outbox),
        sessions,
        BoletaLocalDataSource(db),
        tab,
      ),
    );
    cash = CashRepositoryImpl(
      CashLocalDataSource(
        db,
        clock,
        outbox,
        sessions,
        BoletaLocalDataSource(db),
      ),
    );
    customers = CustomersRepositoryImpl(
      CustomersLocalDataSource(db, clock, tab, sessions),
    );

    final printing = MockReceiptPrinting();
    when(() => printing.printSale(any(), change: any(named: 'change')))
        .thenAnswer((_) async {});
    when(() => printing.printSessionClose(any())).thenAnswer((_) async {});
    who = CurrentUser();
    openSession = OpenCashSessionUseCase(cash, who);
    recordSale = RecordSaleUseCase(sales, who, printing, FakeLicensing());
    voidSale = VoidSaleUseCase(sales, who);
    payTab = RecordTabPaymentUseCase(customers, who);
    voidTabMovement = VoidTabMovementUseCase(customers, who);
    recordMovement = RecordCashMovementUseCase(cash, who);
    closeSession = CloseCashSessionUseCase(cash, who, printing);

    User seeded(UserRole role, UsersTableData row) => User(
      id: row.id,
      name: row.name,
      role: role,
      isActive: row.isActive,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      deletedAt: row.deletedAt,
    );
    final users = await db.select(db.usersTable).get();
    owner = seeded(
      UserRole.admin,
      users.singleWhere((u) => u.role == UserRole.admin.name),
    );
    assistant = seeded(
      UserRole.assistant,
      users.singleWhere((u) => u.role == UserRole.assistant.name),
    );
    catalog = await sales.watchSellablePackagings().first;
    customerIds = {
      for (final c in await customers.watchCustomers().first) c.name: c.id,
    };
  });

  tearDown(() async {
    await who.dispose();
    await db.close();
  });

  T done<T>(Result<T, AppError> result) => switch (result) {
    Success(:final data) => data,
    Error(:final error) => fail('${error.code}: ${error.message}'),
  };

  /// [quantity] of a packaging, with how many empties came back by the name of
  /// the returnable.
  Cart line(
    Cart cart,
    String product,
    int factor,
    int quantity, {
    bool chilled = false,
    Map<String, int> empties = const {},
  }) {
    final packaging = catalog.singleWhere(
      (p) => p.productName == product && p.factor == factor,
    );
    final (added, index) = cart.add(packaging, quantity);
    final cooled = chilled ? added.toggleChilled(index) : added;
    return cooled.setExchanged(index, {
      for (final MapEntry(:key, :value) in empties.entries)
        packaging.deposits
                .singleWhere((d) => d.returnableName == key)
                .returnableProductId:
            value,
    });
  }

  const pilsen = 'Cerveza Pilsen 650ml retornable';
  const cusquena = 'Cerveza Cusqueña 620ml retornable';
  const can = 'Cerveza Pilsen 355ml lata';
  const water = 'Agua Cielo 625ml';
  const incaKola = 'Gaseosa Inca Kola 500ml';
  const rum = 'Ron Cartavio 750ml';
  const bottle = 'Botella 650ml retornable';
  const cashPaid = PaymentMethod.cash;

  /// Ten sales, made four times over the day: S/ 211.50 each time, of which
  /// S/ 18.00 are deposits.
  List<(Cart, Map<PaymentMethod, int>, String?)> tenSales() => [
    // A cold Pilsen with no empty: 4 + 1 + 2 of deposit.
    (line(const Cart(), pilsen, 1, 1, chilled: true), {cashPaid: 700}, null),
    // A cold crate, 8 of its 12 bottles back and not the crate:
    // 45 + 5 + 4 × 2 + 8. In two methods.
    (
      line(const Cart(), pilsen, 12, 1, chilled: true, empties: {bottle: 8}),
      {cashPaid: 4000, PaymentMethod.yape: 2600},
      null,
    ),
    // A six-pack.
    (line(const Cart(), can, 6, 1), {PaymentMethod.yape: 2000}, null),
    // Two waters.
    (line(const Cart(), water, 1, 2), {cashPaid: 300}, null),
    // A rum.
    (line(const Cart(), rum, 1, 1), {PaymentMethod.card: 2800}, null),
    // Two Cusqueñas with their empties and a cold Inca Kola, on the tab:
    // 2 × 5 + 2.50 + 0.50.
    (
      line(
        line(const Cart(), cusquena, 1, 2, empties: {bottle: 2}),
        incaKola,
        1,
        1,
        chilled: true,
      ),
      {PaymentMethod.tab: 1300},
      'Cliente Uno',
    ),
    // Two of 3 litres.
    (
      line(const Cart(), 'Gaseosa Kola Real 3L', 1, 2),
      {PaymentMethod.plin: 1200},
      null,
    ),
    // A pack of fifteen waters.
    (line(const Cart(), water, 15, 1), {cashPaid: 1800}, null),
    // A rum and a Guaraná, 28 + 4.50, part on the tab.
    (
      line(line(const Cart(), rum, 1, 1), 'Gaseosa Guaraná 1.5L', 1, 1),
      {cashPaid: 1250, PaymentMethod.tab: 2000},
      'Cliente Dos',
    ),
    // Three cold cans: 3 × (3.50 + 0.50).
    (line(const Cart(), can, 1, 3, chilled: true), {cashPaid: 1200}, null),
  ];

  test('a day of forty sales, with voids, tabs and cash in and out, balances '
      'to the céntimo', () async {
    // Arrange — S/ 100.00 in the drawer at 10:00.
    who.signIn(owner);
    done(await openSession(const OpenCashSessionParams(openingFloat: 10000)));
    final sales = <({String id, int receiptNumber})>[];

    Future<void> voidNumber(int number) async => done(
      await voidSale(
        VoidSaleParams(
          saleId: sales[number - 1].id,
          reason: 'Se equivocó',
          allowOverdraw: false,
        ),
      ),
    );
    Future<void> move(CashMovementType type, int amount, String why) async =>
        done(
          await recordMovement(
            RecordCashMovementParams(
              type: type,
              amount: amount,
              reason: why,
              allowOverdraw: false,
            ),
          ),
        );
    Future<void> payment(String name, int amount, PaymentMethod method) async =>
        done(
          await payTab(
            RecordTabPaymentParams(
              customerId: customerIds[name]!,
              amount: amount,
              method: method,
            ),
          ),
        );

    // Act — one sale every 22 minutes: the last one is at 00:18, which is still
    // the same business day (ADR-0030).
    for (var round = 0; round < 4; round++) {
      // They take turns at the counter, on the same session (ADR-0036).
      who.signIn(round.isEven ? owner : assistant);
      for (final (cart, payments, customer) in tenSales()) {
        final sale = done(
          await recordSale(
            RecordSaleParams(
              cart: cart,
              payments: [
                for (final MapEntry(:key, :value) in payments.entries)
                  SalePayment(method: key, amount: value),
              ],
              change: 0,
              customerId: customerIds[customer],
            ),
          ),
        );
        sales.add((id: sale.id, receiptNumber: sale.receiptNumber));
        clock.current = clock.current.add(const Duration(minutes: 22));

        switch (sales.length) {
          // The two waters: S/ 3.00 back out of the drawer.
          case 4:
            await voidNumber(4);
          case 10:
            await payment('Cliente Uno', 4500, cashPaid);
          // The crate, by the assistant who sold it: S/ 40.00 back in cash and
          // S/ 26.00 by Yape.
          case 13:
            await voidNumber(12);
          case 15:
            await move(CashMovementType.cashDeposit, 3000, 'Sencillo');
          // Taken by mistake, and voided.
          case 20:
            await payment('Cliente Uno', 1000, cashPaid);
            final history = await customers
                .watchTab(customerIds['Cliente Uno']!)
                .first;
            final mistaken = history.singleWhere(
              (m) => m.isPayment && m.amount == 1000,
            );
            done(
              await voidTabMovement(
                VoidTabMovementParams(
                  movementId: mistaken.id,
                  reason: 'Era otro cliente',
                  allowOverdraw: false,
                ),
              ),
            );
          case 25:
            await move(CashMovementType.withdrawal, 15000, 'Proveedor');
          case 30:
            await payment('Cliente Dos', 5000, PaymentMethod.yape);
          // The one on the tab: nothing leaves the drawer.
          case 36:
            await voidNumber(36);
        }
      }
    }
    expect(sales.map((s) => s.receiptNumber), [
      for (var i = 1; i <= 40; i++) i,
    ]);

    // Assert — the drawer, as she would count it:
    //   100.00 float
    // + 370.00 the cash of four times ten sales, 92.50 each
    // −  43.00 the two voided ones that had cash, 3 + 40
    // +  55.00 what Cliente Uno paid, 45 + 10
    // −  10.00 the payment voided
    // +  30.00 change brought in
    // − 150.00 the supplier
    // = 352.00
    const counted = 35200;
    final open = await cash.watchOpenSession().first;
    expect(open!.expectedAmount, counted);

    who.signIn(owner);
    final closed = done(
      await closeSession(const CloseCashSessionParams(countedAmount: counted)),
    );
    expect(closed.expectedAmount, counted);
    expect(closed.variance, 0);

    // What the close prints. Sold: 4 × 211.50 − 3 − 66 − 13 = 764.00, with
    // 4 × 18 − 16 = 56.00 of deposits in it.
    final summary = await ClosingSummaryLocalDataSource(
      db,
      BoletaLocalDataSource(db),
    ).read(sessionId: closed.id, reprint: false);
    expect(summary.businessDay, DateTime(2026, 12, 10));
    expect((summary.completedSales, summary.voidedSales), (37, 3));
    expect((summary.merchandise, summary.deposits), (70800, 5600));
    expect(summary.totalSold, 76400);
    expect(
      {for (final p in summary.payments) p.method: p.amount},
      {
        PaymentMethod.cash: 32700, // 370 − 3 − 40
        PaymentMethod.yape: 15800, // 4 × (26 + 20) − 26
        PaymentMethod.plin: 4800,
        PaymentMethod.card: 11200,
        PaymentMethod.tab: 11900, // 4 × (13 + 20) − 13
      },
    );
    expect(
      {
        for (final p in summary.tabPayments)
          if (p.amount != 0) p.method: p.amount,
      },
      {PaymentMethod.cash: 4500, PaymentMethod.yape: 5000},
    );
    expect(
      (summary.cashSales, summary.cashTabPayments, summary.voids),
      (37000, 5500, -5300),
    );
    expect(summary.otherMovements, 0);

    // What they owe: 45 + 4 × 13 − 13 − 45, and 120 + 4 × 20 − 50.
    final owed = {
      for (final c in await customers.watchCustomers().first)
        c.name: c.tabBalance,
    };
    expect((owed['Cliente Uno'], owed['Cliente Dos']), (3900, 15000));

    // INV-18: what left the shelf. Each round takes 13 bottles of Pilsen, 9
    // cans, 17 waters and 2 rums; the voided sales give back 2 waters and the
    // crate of 12.
    Future<int> stock(String name) async => (await (db.select(
      db.productsTable,
    )..where((p) => p.name.equals(name))).getSingle()).currentStock;
    expect(await stock(pilsen), 96 - 4 * 13 + 12);
    expect(await stock(can), 72 - 4 * 9);
    expect(await stock(water), 60 - 4 * 17 + 2);
  });
}
