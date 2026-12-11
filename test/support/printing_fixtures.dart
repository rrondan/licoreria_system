import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/features/printing/data/datasources/file_printer_data_source.dart';
import 'package:licoreria_system/features/printing/domain/entities/print_job.dart';
import 'package:licoreria_system/features/printing/domain/entities/print_job_status.dart';
import 'package:licoreria_system/features/printing/domain/entities/print_job_type.dart';
import 'package:licoreria_system/features/printing/domain/entities/receipt.dart';

import 'fake_clock.dart';

/// The fictional store of `docs/domain/03-test-data.md` — never real data.
const ReceiptStore testStore = ReceiptStore(
  tradeName: 'Licoreria Demo',
  ruc: '00000000000',
  address: 'Av. Ejemplo 123, Lima',
  phone: '999 999 999',
  footer: 'Gracias por su compra',
);

/// A two-bottle Pilsen receipt, chilled, with its deposits: S/ 11.00, paid
/// with S/ 24.00 in cash.
///
/// The payments add up to the total, as INV-10 makes every stored sale do; the
/// change is apart. They did not until the PR #12 review (B1), and a receipt
/// that printed the wrong cash passed every test.
Receipt buildReceipt({
  ReceiptStore? store = testStore,
  int receiptNumber = 123,
  DateTime? businessDay,
  List<ReceiptLine>? lines,
  List<ReceiptLine>? deposits,
  int discount = 0,
  List<ReceiptPayment>? payments,
  String? boleta,
  int? change = 1300,
  bool isReprint = false,
  bool opensCashDrawer = true,
}) => Receipt(
  store: store,
  receiptNumber: receiptNumber,
  occurredAt: tenAm.millisecondsSinceEpoch,
  businessDay: businessDay,
  lines:
      lines ??
      const [
        ReceiptLine(
          quantity: 2,
          description: 'Cerveza Pilsen 650ml Botella',
          amount: 900,
          chilledSurcharge: 100,
        ),
      ],
  deposits:
      deposits ??
      const [
        ReceiptLine(
          quantity: 2,
          description: 'Botella 650ml retornable Unidad',
          amount: 100,
          chilledSurcharge: 0,
        ),
      ],
  subtotal: 1100,
  discount: discount,
  total: 1100 - discount,
  payments:
      payments ??
      [ReceiptPayment(method: PaymentMethod.cash, amount: 1100 - discount)],
  boleta: boleta,
  change: change,
  isReprint: isReprint,
  opensCashDrawer: opensCashDrawer,
);

/// A queued print, as the shell's chip and dialog read it.
PrintJob buildPrintJob({
  int id = 1,
  PrintJobType type = PrintJobType.saleReceipt,
  int? receiptNumber = 12,
  PrintJobStatus status = PrintJobStatus.pending,
  int attempts = 0,
  String? lastError,
}) => PrintJob(
  id: id,
  type: type,
  saleId: 'sale-$id',
  receiptNumber: receiptNumber,
  status: status,
  attempts: attempts,
  lastError: lastError,
  createdAt: tenAm.millisecondsSinceEpoch,
);

/// The lines [bytes] print, the ESC/POS commands taken out.
List<String> printedLines(List<int> bytes) =>
    FilePrinterDataSource.readable(bytes).split('\n');
