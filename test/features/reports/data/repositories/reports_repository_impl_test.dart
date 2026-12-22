import 'dart:io';

import 'package:drift/drift.dart' show Table, TableInfo;
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/datasources/folder_opener_data_source.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/inventory/stock_exit_type.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/catalog/data/datasources/catalog_local_data_source.dart';
import 'package:licoreria_system/features/purchases/data/datasources/purchases_local_data_source.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_document_type.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_line.dart';
import 'package:licoreria_system/features/reports/data/datasources/report_files_data_source.dart';
import 'package:licoreria_system/features/reports/data/datasources/reports_local_data_source.dart';
import 'package:licoreria_system/features/reports/data/repositories/reports_repository_impl.dart';
import 'package:licoreria_system/features/reports/domain/entities/period_report.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_period.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/fake_clock.dart';
import '../../../../support/reports_fixtures.dart';
import '../../../../support/sales_fixtures.dart';
import '../../../../support/test_database.dart';

class _MockFolders extends Mock implements FolderOpenerDataSource {}

/// The reports update by themselves, and only when they change (ADR-0022,
/// ADR-0033).
void main() {
  late AppDatabase database;
  late FakeClock clock;
  late ReportTill till;
  late Directory root;
  late _MockFolders folders;
  late ReportsRepositoryImpl repository;

  setUp(() async {
    database = openTestDatabase();
    clock = FakeClock();
    till = ReportTill(database, clock);
    root = Directory.systemTemp.createTempSync('reports_test');
    addTearDown(() => root.deleteSync(recursive: true));
    folders = _MockFolders();
    repository = ReportsRepositoryImpl(
      ReportsLocalDataSource(database, clock),
      ReportFilesDataSource(Directory('${root.path}/reports')),
      folders,
    );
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

  group('a write to one table alone', () {
    final day = DateTime(2026, 12, 10);

    /// Runs [write], says that only [table] changed, and answers what came out
    /// before it, after it, and after saying so again with nothing changed.
    Future<List<PeriodReport>> after(
      TableInfo<Table, Object?> table,
      String write,
    ) async {
      final seen = <PeriodReport>[];
      final subscription = repository
          .watchReport(ReportPeriod.of(ReportPeriodKind.day, day), day)
          .listen(seen.add);
      addTearDown(subscription.cancel);
      await pumpEventQueue();
      expect(seen, hasLength(1));
      await database.customStatement(write);
      for (var i = 0; i < 2; i++) {
        database.markTablesUpdated({table});
        await pumpEventQueue();
      }
      return seen;
    }

    test('should emit once for a payment', () async {
      await till.sellAt(
        DateTime(2026, 12, 10, 10),
        reportCart(rum(), 1),
        payments: const [SalePayment(method: PaymentMethod.yape, amount: 3200)],
      );

      final seen = await after(
        database.salePaymentsTable,
        "UPDATE sale_payments SET method = 'plin'",
      );

      expect(seen, hasLength(2));
      expect(
        [for (final row in seen.last.payments) row.amount],
        [0, 0, 3200, 0, 0],
      );
    });

    test('should emit once for a stock movement', () async {
      await till.openSessionAt(DateTime(2026, 12, 10, 9));
      await till.recordExit(StockExitType.shrinkage, 'prod-rum', 2);

      final seen = await after(
        database.stockMovementsTable,
        "UPDATE stock_movements SET reason = 'Se cayó'",
      );

      expect(seen, hasLength(2));
      expect(seen.last.stockExits.single.reason, 'Se cayó');
    });

    test('should emit once for a cash movement', () async {
      await till.openSessionAt(DateTime(2026, 12, 10, 9));
      await till.recordExit(
        StockExitType.externalWithdrawal,
        'prod-rum',
        1,
        amount: 2900,
      );

      final seen = await after(
        database.cashMovementsTable,
        'UPDATE cash_movements SET amount = 3000',
      );

      expect(seen, hasLength(2));
      expect(seen.last.exitTotals.cashReceived, 3000);
    });

    test('should emit once for a user', () async {
      await till.voidSale(
        await till.sellAt(DateTime(2026, 12, 10, 10), reportCart(rum(), 1)),
      );

      final seen = await after(
        database.usersTable,
        "UPDATE users SET name = 'Rosa María'",
      );

      expect(seen, hasLength(2));
      expect(seen.last.voidedSales.single.voidedByName, 'Rosa María');
    });
  });

  group('the export', () {
    final day = DateTime(2026, 12, 9);
    Future<Result<String, AppError>> export() => repository.exportReport(
      period: ReportPeriod.of(ReportPeriodKind.day, day),
      today: day,
      report: buildReport(sold: 1250),
    );

    test('should write the nine files and answer their folder', () async {
      final result = await export();

      final folder = '${root.path}/reports';
      expect((result as Success<String, AppError>).data, folder);
      expect(Directory(folder).listSync(), hasLength(9));
      expect(
        File('$folder/resumen_2026-12-09_2026-12-09.csv').readAsStringSync(),
        contains('12.50;0;;;0.00;0.00;0.00'),
      );
    });

    test('should answer a failure as it came', () async {
      Directory('${root.path}/reports/pagos_2026-12-09_2026-12-09.csv')
          .createSync(recursive: true);

      final result = await export();

      expect(
        result,
        isA<Error<String, AppError>>().having(
          (e) => e.error.message,
          'message',
          'No se pudo guardar pagos_2026-12-09_2026-12-09.csv. Ciérralo si '
              'está abierto y vuelve a intentarlo.',
        ),
      );
    });

    test('should open that folder, and answer when it does not open', () async {
      registerFallbackValue(Directory(''));
      when(() => folders.open(any())).thenAnswer((_) async {});

      expect(await repository.openFolder(), isA<Success<void, AppError>>());

      final opened =
          verify(() => folders.open(captureAny())).captured.single as Directory;
      expect(opened.path, '${root.path}/reports');

      const failure = AppError.unknown(
        message: 'No se pudo abrir la carpeta.',
        code: null,
        context: null,
      );
      when(() => folders.open(any())).thenThrow(failure);

      expect(
        await repository.openFolder(),
        isA<Error<void, AppError>>().having((e) => e.error, 'error', failure),
      );
    });
  });

  test('should answer today\'s business day', () async {
    clock.current = DateTime(2026, 12, 11, 0, 30);

    final result = await repository.businessToday();

    expect((result as Success).data, DateTime(2026, 12, 10));
  });
}
