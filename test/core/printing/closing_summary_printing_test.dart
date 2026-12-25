import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/datasources/boleta_local_data_source.dart';
import 'package:licoreria_system/core/datasources/cash_session_local_data_source.dart';
import 'package:licoreria_system/core/datasources/inventory_local_data_source.dart';
import 'package:licoreria_system/core/datasources/tab_local_data_source.dart';
import 'package:licoreria_system/core/logging/app_logger.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/features/cash/data/datasources/cash_local_data_source.dart';
import 'package:licoreria_system/features/cash/data/repositories/cash_repository_impl.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement_type.dart';
import 'package:licoreria_system/features/cash/domain/usecases/close_cash_session_usecase.dart';
import 'package:licoreria_system/features/cash/domain/usecases/record_cash_movement_usecase.dart';
import 'package:licoreria_system/features/printing/data/datasources/closing_summary_local_data_source.dart';
import 'package:licoreria_system/features/printing/data/datasources/file_printer_data_source.dart';
import 'package:licoreria_system/features/printing/data/datasources/print_queue_local_data_source.dart';
import 'package:licoreria_system/features/printing/data/datasources/printer_settings_data_source.dart';
import 'package:licoreria_system/features/printing/data/renderers/esc_pos_receipt_renderer.dart';
import 'package:licoreria_system/features/printing/data/repositories/print_queue_repository_impl.dart';
import 'package:licoreria_system/features/printing/data/repositories/printer_repository_impl.dart';
import 'package:licoreria_system/features/printing/domain/entities/print_job_type.dart';
import 'package:licoreria_system/features/printing/domain/usecases/print_queue_worker.dart';
import 'package:licoreria_system/features/printing/domain/usecases/receipt_printing_service.dart';
import 'package:licoreria_system/features/sales/data/datasources/sales_local_data_source.dart';
import 'package:licoreria_system/features/sales/data/repositories/sales_repository_impl.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';
import 'package:licoreria_system/features/sales/domain/usecases/record_sale_usecase.dart';
import 'package:licoreria_system/features/sales/domain/usecases/void_sale_usecase.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/boleta_fixtures.dart';
import '../../support/fake_clock.dart';
import '../../support/license_mocks.dart';
import '../../support/sales_fixtures.dart';
import '../../support/test_database.dart';
import '../../support/user_fixtures.dart';

class _MockAppLogger extends Mock implements AppLogger {}

class _MockPreferences extends Mock implements SharedPreferencesAsync {}

/// From a day at the counter to its closing summary on paper (BR-74), every
/// real piece in between: sales, a void, movements by hand, the close, the
/// queue, the worker and the file printer.
void main() {
  late AppDatabase db;
  late Directory directory;
  late PrintQueueWorker worker;
  late ReceiptPrintingService printing;
  late RecordSaleUseCase recordSale;
  late VoidSaleUseCase voidSale;
  late RecordCashMovementUseCase recordMovement;
  late CloseCashSessionUseCase closeSession;

  setUp(() async {
    db = openTestDatabase();
    await seedSalesCatalog(db);
    await openSalesSession(db);
    directory = await Directory.systemTemp.createTemp('closes');

    final clock = FakeClock();
    final outbox = OutboxWriter(db, clock);
    final sessions = CashSessionLocalDataSource(db, clock, outbox);
    const renderer = EscPosReceiptRenderer();
    final logger = _MockAppLogger();
    final preferences = _MockPreferences();
    when(() => preferences.getString(any()))
        .thenAnswer((_) async => FilePrinterDataSource.printerName);
    final queue = PrintQueueRepositoryImpl(
      PrintQueueLocalDataSource(db, clock),
      ClosingSummaryLocalDataSource(db, BoletaLocalDataSource(db)),
      renderer,
    );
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
    printing = ReceiptPrintingService(queue, logger);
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
    final admin = signedInAdmin();
    recordSale = RecordSaleUseCase(sales, admin, printing, FakeLicensing());
    voidSale = VoidSaleUseCase(sales, admin);
    recordMovement = RecordCashMovementUseCase(cash, admin);
    closeSession = CloseCashSessionUseCase(cash, admin, printing);
  });

  tearDown(() async {
    await worker.stop();
    await db.close();
    await directory.delete(recursive: true);
  });

  Future<String> sell(Cart cart, PaymentMethod method, int amount) async {
    final result = await recordSale(
      RecordSaleParams(
        cart: cart,
        payments: [SalePayment(method: method, amount: amount)],
        change: 0,
      ),
    );
    return result.dataOrNull!.id;
  }

  Future<void> move(CashMovementType type, int amount, String reason) async {
    final result = await recordMovement(
      RecordCashMovementParams(
        type: type,
        amount: amount,
        reason: reason,
        allowOverdraw: false,
      ),
    );
    expect(result.errorOrNull, isNull);
  }

  /// Once [count] closing summaries have left the queue.
  Future<List<String>> closesPrinted(int count) async {
    await db
        .select(db.printQueueTable)
        .watch()
        .firstWhere(
          (rows) =>
              rows
                  .where(
                    (row) =>
                        row.type == PrintJobType.sessionClose.stored &&
                        row.status == 'printed',
                  )
                  .length ==
              count,
        );
    return [
      for (final file in directory.listSync().whereType<File>())
        if (file.path.endsWith('.txt'))
          if (file.readAsStringSync() case final text
              when text.contains('CIERRE DE CAJA'))
            text,
    ];
  }

  test('the close prints what was sold, what moved by hand and the count; '
      'printed again, it says so', () async {
    // Arrange — S/ 50.00 of float; a rum in cash, a Pilsen by Yape with its
    // deposit, and a rum in cash that is voided.
    await worker.start();
    await sell(cartOf([(rum(), 1)]), PaymentMethod.cash, 3200);
    await sell(cartOf([(pilsenBottle(), 1)]), PaymentMethod.yape, 500);
    final mistaken = await sell(cartOf([(rum(), 1)]), PaymentMethod.cash, 3200);
    final voided = await voidSale(
      VoidSaleParams(
        saleId: mistaken,
        reason: 'Se equivocó',
        allowOverdraw: false,
      ),
    );
    expect(voided.errorOrNull, isNull);
    await move(CashMovementType.cashDeposit, 2000, 'Sencillo del banco');
    await move(CashMovementType.withdrawal, 1000, 'Pago de hielo');

    // Act — 50 + 64 − 32 + 20 − 10 = 92.00 expected.
    final closed = await closeSession(
      const CloseCashSessionParams(
        countedAmount: 9000,
        notes: 'Faltó contar',
        consolidatedBoleta: testBoleta,
      ),
    );
    expect(closed.errorOrNull, isNull);
    final first = (await closesPrinted(1)).single;

    // Assert
    final lines = first.split(RegExp(r'\r?\n'));
    void hasLine(String label, String amount) => expect(
      lines,
      contains(allOf(startsWith(label), endsWith(' $amount'))),
      reason: '$label … $amount in\n$first',
    );
    hasLine('Ventas: 2', 'Anuladas: 1');
    hasLine('Vendido', '36.50');
    hasLine('Depositos de envases', '0.50');
    hasLine('TOTAL VENDIDO', 'S/ 37.00');
    hasLine('  Efectivo', '32.00');
    hasLine('  Yape', '5.00');
    hasLine('Ventas en efectivo', '64.00');
    hasLine('Anulaciones', '-32.00');
    hasLine('  Sencillo del banco', '20.00');
    hasLine('  Pago de hielo', '-10.00');
    hasLine('ESPERADO', 'S/ 92.00');
    hasLine('CONTADO', 'S/ 90.00');
    hasLine('FALTAN', 'S/ 2.00');
    // BR-43: the Pilsen without its deposit; the rum apart, the voided one out.
    hasLine('Sin boleta hasta S/ 5.00 (1)', '4.50');
    hasLine('  Boleta unica', '001-000046');
    hasLine('Sin boleta, mas de S/ 5.00 (1)', '32.00');
    expect(first, contains('Nota: Falto contar'));
    expect(first, isNot(contains('REIMPRESION')));

    // Act
    final again = await printing.reprintLastClose();
    expect(again.errorOrNull, isNull);
    final both = await closesPrinted(2);

    // Assert
    expect(both.where((text) => text.contains('REIMPRESION')), hasLength(1));
  });
}
