import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/datasources/boleta_local_data_source.dart';
import 'package:licoreria_system/core/datasources/cash_session_local_data_source.dart';
import 'package:licoreria_system/core/datasources/inventory_local_data_source.dart';
import 'package:licoreria_system/core/datasources/tab_local_data_source.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/logging/app_logger.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/printing/data/datasources/closing_summary_local_data_source.dart';
import 'package:licoreria_system/features/printing/data/datasources/file_printer_data_source.dart';
import 'package:licoreria_system/features/printing/data/datasources/print_queue_local_data_source.dart';
import 'package:licoreria_system/features/printing/data/datasources/printer_settings_data_source.dart';
import 'package:licoreria_system/features/printing/data/renderers/esc_pos_receipt_renderer.dart';
import 'package:licoreria_system/features/printing/data/repositories/print_queue_repository_impl.dart';
import 'package:licoreria_system/features/printing/data/repositories/printer_repository_impl.dart';
import 'package:licoreria_system/features/printing/domain/entities/print_job_status.dart';
import 'package:licoreria_system/features/printing/domain/usecases/print_queue_worker.dart';
import 'package:licoreria_system/features/printing/domain/usecases/receipt_printing_service.dart';
import 'package:licoreria_system/features/sales/data/datasources/sales_local_data_source.dart';
import 'package:licoreria_system/features/sales/data/repositories/sales_repository_impl.dart';
import 'package:licoreria_system/features/sales/domain/entities/recorded_sale.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';
import 'package:licoreria_system/features/sales/domain/usecases/record_sale_usecase.dart';
import 'package:licoreria_system/features/sales/domain/usecases/void_sale_usecase.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/customers_fixtures.dart';
import '../../support/fake_clock.dart';
import '../../support/license_mocks.dart';
import '../../support/sales_fixtures.dart';
import '../../support/test_database.dart';
import '../../support/user_fixtures.dart';

class _MockAppLogger extends Mock implements AppLogger {}

class _MockPreferences extends Mock implements SharedPreferencesAsync {}

/// From a sale at the counter to paper, every real piece in between: the sale's
/// transaction, the queue, the worker and the file printer (ADR-0028).
///
/// Each piece passed its own tests while the ticket printed the wrong cash,
/// because nothing joined them (PR #12 review, B1 and 7).
void main() {
  late AppDatabase db;
  late Directory directory;
  late _MockPreferences preferences;
  late PrintQueueRepositoryImpl queue;
  late PrintQueueWorker worker;
  late RecordSaleUseCase recordSale;
  late VoidSaleUseCase voidSale;

  const drawer = [0x1B, 0x40, 0x1B, 0x70, 0x00, 0x19, 0xFA];

  setUp(() async {
    db = openTestDatabase();
    await seedSalesCatalog(db);
    await openSalesSession(db);
    directory = await Directory.systemTemp.createTemp('tickets');

    final clock = FakeClock();
    final outbox = OutboxWriter(db, clock);
    const renderer = EscPosReceiptRenderer();
    final logger = _MockAppLogger();
    queue = PrintQueueRepositoryImpl(
      PrintQueueLocalDataSource(db, clock),
      ClosingSummaryLocalDataSource(db, BoletaLocalDataSource(db)),
      renderer,
    );
    preferences = _MockPreferences();
    worker = PrintQueueWorker(
      queue,
      PrinterRepositoryImpl(
        FilePrinterDataSource(directory),
        PrinterSettingsDataSource(preferences),
        renderer,
        clock,
      ),
      logger,
      retryDelay: Duration.zero,
    );
    final sales = SalesRepositoryImpl(
      SalesLocalDataSource(
        db,
        clock,
        outbox,
        InventoryLocalDataSource(db, clock, outbox),
        CashSessionLocalDataSource(db, clock, outbox),
        BoletaLocalDataSource(db),
        TabLocalDataSource(db, clock, outbox),
      ),
    );
    final admin = signedInAdmin();
    recordSale = RecordSaleUseCase(
      sales,
      admin,
      ReceiptPrintingService(queue, logger),
      FakeLicensing(),
    );
    voidSale = VoidSaleUseCase(sales, admin);
  });

  tearDown(() async {
    await worker.stop();
    await db.close();
    await directory.delete(recursive: true);
  });

  void printerIs(String? name) =>
      when(() => preferences.getString(any())).thenAnswer((_) async => name);

  /// One rum, S/ 32.00, paid with S/ 50.00 in cash.
  Future<RecordedSale> sellRum() async {
    final result = await recordSale(
      RecordSaleParams(
        cart: cartOf([(rum(), 1)]),
        payments: const [SalePayment(method: PaymentMethod.cash, amount: 3200)],
        change: 1800,
      ),
    );
    return (result as Success<RecordedSale, AppError>).data;
  }

  /// Once the one ticket in the queue is [status].
  Future<void> ticketIs(PrintJobStatus status) => db
      .select(db.printQueueTable)
      .watch()
      .firstWhere((rows) => rows.any((row) => row.status == status.name));

  List<File> printed(String extension) => directory
      .listSync()
      .whereType<File>()
      .where((file) => file.path.endsWith(extension))
      .toList();

  test('a cash sale prints the cash the customer gave, the total and the '
      'change, and opens the drawer', () async {
    // Arrange
    printerIs(FilePrinterDataSource.printerName);
    await worker.start();

    // Act
    await sellRum();
    await ticketIs(PrintJobStatus.printed);

    // Assert
    final lines = printed('.txt').single.readAsLinesSync();
    String lineOf(String label) =>
        lines.singleWhere((line) => line.trimLeft().startsWith(label));
    expect(lineOf('TOTAL'), endsWith('S/ 32.00'));
    expect(lineOf('Efectivo'), endsWith('S/ 50.00'));
    expect(lineOf('Vuelto'), endsWith('S/ 18.00'));
    expect(lineOf('1  Ron Cartavio 750ml Botella'), endsWith('32.00'));
    expect(
      printed('.bin').single.readAsBytesSync().take(drawer.length),
      drawer,
    );
  });

  test('BR-90, BR-94: with no printer the sale stands and the ticket waits; '
      'printed later, it does not open the drawer', () async {
    // Arrange
    printerIs(null);
    await worker.start();

    // Act
    await sellRum();
    await ticketIs(PrintJobStatus.failed);
    expect(printed('.bin'), isEmpty);
    printerIs(FilePrinterDataSource.printerName);
    await queue.retryFailed();
    await ticketIs(PrintJobStatus.printed);

    // Assert
    final bytes = printed('.bin').single.readAsBytesSync();
    expect(bytes.take(2), drawer.take(2));
    expect(bytes.sublist(2, drawer.length), isNot(drawer.sublist(2)));
    expect(printed('.txt').single.readAsStringSync(), contains('S/ 50.00'));
  });

  test('a sale voided while its ticket waits never prints it', () async {
    // Arrange
    printerIs(null);
    await worker.start();
    final sale = await sellRum();
    await ticketIs(PrintJobStatus.failed);

    // Act
    final voided = await voidSale(
      VoidSaleParams(
        saleId: sale.id,
        reason: 'Se equivocó',
        allowOverdraw: true,
      ),
    );
    printerIs(FilePrinterDataSource.printerName);
    await queue.retryFailed();
    await worker.drain();

    // Assert
    expect(voided, isA<Success<void, AppError>>());
    expect(printed('.bin'), isEmpty);
    expect(await queue.watchUnprinted().first, isEmpty);
  });

  test('F9: a sale on the tab prints whose it is and what went on it, and '
      'the drawer stays shut', () async {
    // Arrange
    printerIs(FilePrinterDataSource.printerName);
    await insertTestCustomer(db);
    await worker.start();

    // Act
    final result = await recordSale(
      RecordSaleParams(
        cart: cartOf([(rum(), 1)]),
        payments: const [SalePayment(method: PaymentMethod.tab, amount: 3200)],
        customerId: 'customer-1',
        change: 0,
      ),
    );
    expect(result.errorOrNull, isNull);
    await ticketIs(PrintJobStatus.printed);

    // Assert
    final lines = printed('.txt').single.readAsLinesSync();
    expect(lines, contains(startsWith('Cliente: Cliente Uno')));
    expect(lines.singleWhere((l) => l.contains('Fiado')), endsWith(' 32.00'));
    expect(
      printed('.bin').single.readAsBytesSync().take(drawer.length),
      isNot(drawer),
    );
  });
}
