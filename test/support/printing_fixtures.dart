import 'package:licoreria_system/core/boleta/undocumented_sales.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/features/printing/data/datasources/file_printer_data_source.dart';
import 'package:licoreria_system/features/printing/domain/entities/closing_summary.dart';
import 'package:licoreria_system/features/printing/domain/entities/print_job.dart';
import 'package:licoreria_system/features/printing/domain/entities/print_job_status.dart';
import 'package:licoreria_system/features/printing/domain/entities/print_job_type.dart';
import 'package:licoreria_system/features/printing/domain/entities/receipt.dart';

import 'boleta_fixtures.dart';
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
  String? customerName,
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
  customerName: customerName,
  change: change,
  isReprint: isReprint,
  opensCashDrawer: opensCashDrawer,
);

/// A closing summary that adds up, as every stored close does: S/ 100.00 of
/// float + 250.00 − 32.00 + 20.00 − 80.00 = S/ 258.00 expected, S/ 2.00 short.
ClosingSummary buildClosingSummary({
  int discounts = 0,
  int countedAmount = 25600,
  int otherMovements = 0,
  List<ReceiptPayment> tabPayments = const [],
  int cashTabPayments = 0,
  List<ClosingMovement> externalWithdrawals = const [],
  List<ClosingMovement> withdrawals = const [
    ClosingMovement(reason: 'Pago de hielo', amount: -5000),
    ClosingMovement(reason: 'Pasaje', amount: -3000),
  ],
  String? notes = 'di vuelto de más',
  UndocumentedSales undocumented = noUndocumentedSales,
  String? consolidatedBoleta,
  bool isReprint = false,
}) {
  final expected =
      10000 +
      25000 -
      3200 +
      2000 +
      externalWithdrawals.fold<int>(0, (sum, m) => sum + m.amount) +
      withdrawals.fold<int>(0, (sum, m) => sum + m.amount) +
      cashTabPayments +
      otherMovements;
  return ClosingSummary(
    businessDay: DateTime(2026, 12, 10),
    openedAt: tenAm.millisecondsSinceEpoch,
    openedBy: 'Rosa',
    closedAt: tenAm.add(const Duration(hours: 13)).millisecondsSinceEpoch,
    closedBy: 'Luis',
    completedSales: 18,
    voidedSales: 1,
    merchandise: 34000 + discounts,
    deposits: 1300,
    discounts: discounts,
    payments: const [
      ReceiptPayment(method: PaymentMethod.cash, amount: 21800),
      ReceiptPayment(method: PaymentMethod.yape, amount: 9000),
      ReceiptPayment(method: PaymentMethod.plin, amount: 0),
      ReceiptPayment(method: PaymentMethod.card, amount: 4500),
      ReceiptPayment(method: PaymentMethod.tab, amount: 0),
    ],
    tabPayments: tabPayments,
    cashTabPayments: cashTabPayments,
    openingFloat: 10000,
    cashSales: 25000,
    voids: -3200,
    cashDeposits: const [
      ClosingMovement(reason: 'Sencillo del banco', amount: 2000),
    ],
    externalWithdrawals: externalWithdrawals,
    withdrawals: withdrawals,
    returnableRefunds: 0,
    otherMovements: otherMovements,
    expectedAmount: expected,
    countedAmount: countedAmount,
    variance: countedAmount - expected,
    notes: notes,
    undocumented: undocumented,
    consolidatedBoleta: consolidatedBoleta,
    isReprint: isReprint,
  );
}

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
