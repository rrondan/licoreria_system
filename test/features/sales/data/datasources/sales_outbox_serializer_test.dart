import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/datasources/boleta_local_data_source.dart';
import 'package:licoreria_system/core/datasources/cash_session_local_data_source.dart';
import 'package:licoreria_system/core/datasources/inventory_local_data_source.dart';
import 'package:licoreria_system/core/datasources/tab_local_data_source.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/features/sales/data/datasources/sales_local_data_source.dart';
import 'package:licoreria_system/features/sales/data/datasources/sales_outbox_serializer.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';

import '../../../../support/fake_clock.dart';
import '../../../../support/sales_fixtures.dart';
import '../../../../support/test_database.dart';

/// ADR-0029: each payload is the whole row, by the names the row class uses.
///
/// Compared with the row's own `toJson`, which drift generates from the table:
/// a column added to `sales`, `sale_lines` or `sale_payments` and left out of
/// the serializer fails here, instead of never reaching `sync_outbox` while
/// every other test stays green (PR #10 review, suggestion 3).
void main() {
  late AppDatabase database;

  setUp(() async {
    database = openTestDatabase();
    final clock = FakeClock();
    final outbox = OutboxWriter(database, clock);
    await seedSalesCatalog(database);
    await openSalesSession(database);
    // One sale with a chilled line, a deposit line and two payments, so every
    // kind of row exists and its nullable columns are exercised.
    final cart = cartOf([(pilsenBottle(), 2), (rum(), 1)]).toggleChilled(0);
    await SalesLocalDataSource(
      database,
      clock,
      outbox,
      InventoryLocalDataSource(database, clock, outbox),
      CashSessionLocalDataSource(database, clock, outbox),
      BoletaLocalDataSource(database),
      TabLocalDataSource(database, clock, outbox),
    ).recordSale(
      cart: cart,
      customerId: null,
      payments: [
        const SalePayment(method: PaymentMethod.cash, amount: 2000),
        SalePayment(method: PaymentMethod.yape, amount: cart.total - 2000),
      ],
      userId: 'user-admin',
      boleta: null,
    );
  });

  tearDown(() => database.close());

  test('sale carries every column of its row', () async {
    final row = await database.select(database.salesTable).getSingle();
    expect(SalesOutboxSerializer.sale(row), row.toJson());
  });

  test('saleLine carries every column of its row, deposit lines too', () async {
    final rows = await database.select(database.saleLinesTable).get();
    expect(rows.where((r) => r.isReturnableLine), isNotEmpty);
    for (final row in rows) {
      expect(SalesOutboxSerializer.saleLine(row), row.toJson());
    }
  });

  test('salePayment carries every column of its row', () async {
    final rows = await database.select(database.salePaymentsTable).get();
    expect(rows, hasLength(2));
    for (final row in rows) {
      expect(SalesOutboxSerializer.salePayment(row), row.toJson());
    }
  });
}
