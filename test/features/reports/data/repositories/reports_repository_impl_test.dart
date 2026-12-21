import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/data/datasources/catalog_local_data_source.dart';
import 'package:licoreria_system/features/catalog/domain/entities/stock_exit_type.dart';
import 'package:licoreria_system/features/purchases/data/datasources/purchases_local_data_source.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_document_type.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_line.dart';
import 'package:licoreria_system/features/reports/data/datasources/reports_local_data_source.dart';
import 'package:licoreria_system/features/reports/data/repositories/reports_repository_impl.dart';
import 'package:licoreria_system/features/reports/domain/entities/period_report.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_period.dart';

import '../../../../support/fake_clock.dart';
import '../../../../support/reports_fixtures.dart';
import '../../../../support/sales_fixtures.dart';
import '../../../../support/test_database.dart';

/// The reports update by themselves, and only when they change (ADR-0022,
/// ADR-0033).
void main() {
  late AppDatabase database;
  late FakeClock clock;
  late ReportTill till;
  late ReportsRepositoryImpl repository;

  setUp(() async {
    database = openTestDatabase();
    clock = FakeClock();
    till = ReportTill(database, clock);
    repository = ReportsRepositoryImpl(ReportsLocalDataSource(database, clock));
    await seedSalesCatalog(database);
  });

  tearDown(() => database.close());

  test('should emit again after a sale, a void, a purchase and a stock exit, '
      'and not after a write that changes nothing', () async {
    final seen = <PeriodReport>[];
    final subscription = repository
        .watchReport(
          ReportPeriod.of(ReportPeriodKind.day, DateTime(2026, 12, 10)),
          DateTime(2026, 12, 10),
        )
        .listen(seen.add);
    await pumpEventQueue();
    expect(seen, hasLength(1));

    final sale = await till.sellAt(
      DateTime(2026, 12, 10, 10),
      reportCart(pilsenBottle(), 1),
    );
    await pumpEventQueue();
    expect(seen.last.figures.sold, 450);

    await till.voidSale(sale);
    await pumpEventQueue();
    expect(seen.last.figures.sold, 0);

    final outbox = OutboxWriter(database, clock);
    await PurchasesLocalDataSource(
      database,
      clock,
      outbox,
      till.inventory,
    ).recordPurchase(
      lines: const [
        PurchaseLine(
          productId: 'prod-rum',
          packagingId: 'pack-rum',
          factor: 1,
          packs: 6,
          costPerPack: 2400,
        ),
      ],
      documentType: PurchaseDocumentType.none,
      documentNumber: null,
      userId: 'user-admin',
      authorizedByUserId: null,
      supplierId: null,
      handedReturnables: const [],
    );
    await pumpEventQueue();
    expect(
      seen.last.nonMoving.singleWhere((p) => p.productId == 'prod-rum').stock,
      18,
    );

    await CatalogLocalDataSource(
      database,
      clock,
      outbox,
      till.inventory,
      till.sessions,
    ).recordStockExit(
      productId: 'prod-rum',
      type: StockExitType.shrinkage,
      units: 1,
      reason: 'Se rompió',
      amount: null,
      userId: 'user-admin',
    );
    await pumpEventQueue();
    expect(
      seen.last.nonMoving.singleWhere((p) => p.productId == 'prod-rum').stock,
      17,
    );

    final emissions = seen.length;
    await database.customStatement('UPDATE products SET updated_at = 5');
    database.markTablesUpdated({database.productsTable, database.salesTable});
    await pumpEventQueue();

    expect(seen, hasLength(emissions));
    await subscription.cancel();
  });

  test('should answer today\'s business day', () async {
    clock.current = DateTime(2026, 12, 11, 0, 30);

    final result = await repository.businessToday();

    expect((result as Success).data, DateTime(2026, 12, 10));
  });
}
