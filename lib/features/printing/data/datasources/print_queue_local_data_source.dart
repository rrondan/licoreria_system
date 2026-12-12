import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/store_cutoff.dart';
import 'package:licoreria_system/core/datasources/base_local_data_source.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/core/utils/business_day.dart';
import 'package:licoreria_system/core/utils/clock.dart';
import 'package:licoreria_system/features/printing/constants/printing_strings.dart';
import 'package:licoreria_system/features/printing/data/renderers/esc_pos_receipt_renderer.dart';
import 'package:licoreria_system/features/printing/domain/entities/print_job.dart';
import 'package:licoreria_system/features/printing/domain/entities/print_job_status.dart';
import 'package:licoreria_system/features/printing/domain/entities/print_job_type.dart';
import 'package:licoreria_system/features/printing/domain/entities/receipt.dart';

/// `print_queue`, and the sale a receipt is read from — ADR-0027.
///
/// **It reads the sales and store tables with its own queries.** A feature
/// never imports another (CLAUDE.md, Architecture); the tables are shared
/// through `AppDatabase`, as the sales datasource reads the catalog's. And it
/// reads the sale's snapshots only — `sale_lines` as sold, never `products`
/// (prohibition 9): a reprint months later says what was charged then.
///
/// **A voided sale's ticket is out of the queue** (decided 2026-12-11): every
/// read here leaves it out by looking at the sale, so the void itself — the
/// sales feature's transaction — needs to know nothing of printing, and the
/// two can never disagree.
@lazySingleton
class PrintQueueLocalDataSource extends BaseLocalDataSource {
  const PrintQueueLocalDataSource(super.database, this._clock);

  final Clock _clock;

  static const String _boleta = 'boleta';
  static const String _voided = 'voided';

  /// Pending and failed prints, oldest first, with the receipt number of the
  /// sale each one prints. One whose sale was voided is not waiting any more.
  Stream<List<PrintJob>> watchUnprinted() => database
      .customSelect(
        'SELECT q.id, q.type, q.sale_id, q.status, q.attempts, q.last_error, '
        'q.created_at, s.receipt_number '
        'FROM print_queue q LEFT JOIN sales s ON s.id = q.sale_id '
        "WHERE q.status <> 'printed' "
        "AND (s.status IS NULL OR s.status <> '$_voided') ORDER BY q.id",
        readsFrom: {database.printQueueTable, database.salesTable},
      )
      .watch()
      .map(
        (rows) => [
          for (final row in rows)
            PrintJob(
              id: row.read<int>('id'),
              type: PrintJobType.fromStored(row.read<String>('type')),
              saleId: row.read<String?>('sale_id'),
              receiptNumber: row.read<int?>('receipt_number'),
              status: PrintJobStatus.values.byName(row.read<String>('status')),
              attempts: row.read<int>('attempts'),
              lastError: row.read<String?>('last_error'),
              createdAt: row.read<int>('created_at'),
            ),
        ],
      );

  /// Sale [saleId]'s receipt, from what was stored when it was sold.
  Future<Receipt> readReceipt({
    required String saleId,
    required int? change,
    required bool reprint,
  }) => guard(() async {
    final sale =
        await (database.select(database.salesTable)
              ..where((s) => s.id.equals(saleId) & s.deletedAt.isNull()))
            .getSingleOrNull();
    if (sale == null) {
      throw const AppError.business(
        message: PrintingStrings.saleNotFound,
        code: 'not-found',
        context: 'readReceipt',
      );
    }
    if (sale.status == _voided) {
      throw AppError.business(
        message: AppStrings.replace(PrintingStrings.saleVoided, {
          'number': '${sale.receiptNumber}',
        }),
        code: 'voided',
        context: 'readReceipt',
      );
    }
    final store = await database.select(database.storeTable).getSingleOrNull();
    final lines = await database
        .customSelect(
          'SELECT product_name, packaging_name, packaging_quantity, '
          'unit_price, is_chilled, applied_chilled_surcharge, '
          'is_returnable_line FROM sale_lines '
          'WHERE sale_id = ? AND deleted_at IS NULL ORDER BY rowid',
          variables: [Variable.withString(saleId)],
          readsFrom: {database.saleLinesTable},
        )
        .get();
    final payments = await database
        .customSelect(
          'SELECT method, amount FROM sale_payments '
          'WHERE sale_id = ? AND deleted_at IS NULL ORDER BY rowid',
          variables: [Variable.withString(saleId)],
          readsFrom: {database.salePaymentsTable},
        )
        .get();

    ReceiptLine lineOf(QueryRow row) {
      final quantity = row.read<int>('packaging_quantity');
      return ReceiptLine(
        quantity: quantity,
        description:
            '${row.read<String>('product_name')} '
            '${row.read<String>('packaging_name')}',
        amount: row.read<int>('unit_price') * quantity,
        chilledSurcharge: row.read<bool>('is_chilled')
            ? row.read<int>('applied_chilled_surcharge') * quantity
            : 0,
      );
    }

    final cutoff = await database.readCutoffMinutes();
    final soldAt = DateTime.fromMillisecondsSinceEpoch(sale.occurredAt);
    final businessDay = BusinessDay.of(sale.occurredAt, cutoffMinutes: cutoff);
    final receiptPayments = [
      for (final row in payments)
        ReceiptPayment(
          method: PaymentMethod.values.byName(row.read<String>('method')),
          amount: row.read<int>('amount'),
        ),
    ];
    final customer = sale.customerId == null
        ? null
        : await (database.select(
            database.customersTable,
          )..where((c) => c.id.equals(sale.customerId!))).getSingleOrNull();
    return Receipt(
      store: store == null
          ? null
          : ReceiptStore(
              tradeName: store.tradeName,
              ruc: store.ruc,
              address: store.address,
              phone: store.phone,
              footer: store.receiptFooter,
            ),
      receiptNumber: sale.receiptNumber,
      occurredAt: sale.occurredAt,
      businessDay:
          businessDay == DateTime(soldAt.year, soldAt.month, soldAt.day)
          ? null
          : businessDay,
      lines: [
        for (final row in lines)
          if (!row.read<bool>('is_returnable_line')) lineOf(row),
      ],
      deposits: [
        for (final row in lines)
          if (row.read<bool>('is_returnable_line')) lineOf(row),
      ],
      subtotal: sale.subtotal,
      discount: sale.discount,
      total: sale.total,
      payments: receiptPayments,
      boleta: sale.issuedDocument == _boleta
          ? [sale.documentSeries, sale.documentNumber].nonNulls.join('-')
          : null,
      customerName: customer?.name,
      change: change,
      isReprint: reprint,
      opensCashDrawer:
          !reprint &&
          receiptPayments.any((p) => p.method == PaymentMethod.cash),
    );
  }, context: 'readReceipt');

  /// Puts [bytes] in the queue, pending.
  Future<void> insert({
    required PrintJobType type,
    required String? saleId,
    required List<int> bytes,
  }) => guard(
    () => database
        .into(database.printQueueTable)
        .insert(
          PrintQueueTableCompanion.insert(
            type: type.stored,
            saleId: Value(saleId),
            payload: Uint8List.fromList(bytes),
            createdAt: _clock.now().millisecondsSinceEpoch,
          ),
        ),
    context: 'enqueue',
  );

  /// The oldest pending print, or `null`. A voided sale's is passed over.
  Future<QueuedPrint?> nextPending() => guard(() async {
    final row =
        await (database.select(database.printQueueTable)
              ..where(
                (q) =>
                    q.status.equals(PrintJobStatus.pending.name) &
                    _ofVoidedSale(q).not(),
              )
              ..orderBy([(q) => OrderingTerm(expression: q.id)])
              ..limit(1))
            .getSingleOrNull();
    return row == null
        ? null
        : QueuedPrint(id: row.id, attempts: row.attempts, bytes: row.payload);
  }, context: 'nextPending');

  /// Whether [queued]'s sale was voided. `false` for a print of no sale.
  Expression<bool> _ofVoidedSale($PrintQueueTableTable queued) => existsQuery(
    database.select(database.salesTable)
      ..where((s) => s.id.equalsExp(queued.saleId) & s.status.equals(_voided)),
  );

  Future<void> markPrinted(int id) => guard(
    () =>
        (database.update(
          database.printQueueTable,
        )..where((q) => q.id.equals(id))).write(
          PrintQueueTableCompanion(
            status: Value(PrintJobStatus.printed.name),
            lastError: const Value(null),
          ),
        ),
    context: 'markPrinted',
  );

  /// One more failed attempt; `failed` once it reaches the limit. The bytes
  /// lose the drawer pulse: only the first attempt opens it (BR-94).
  Future<void> markAttemptFailed(int id, String error) => transaction(() async {
    final row = await (database.select(
      database.printQueueTable,
    )..where((q) => q.id.equals(id))).getSingleOrNull();
    if (row == null) return;
    final attempts = row.attempts + 1;
    await (database.update(
      database.printQueueTable,
    )..where((q) => q.id.equals(id))).write(
      PrintQueueTableCompanion(
        attempts: Value(attempts),
        lastError: Value(error),
        payload: Value(_withoutDrawerPulse(row.payload)),
        status: Value(
          attempts >= PrintJob.maxAutomaticAttempts
              ? PrintJobStatus.failed.name
              : PrintJobStatus.pending.name,
        ),
      ),
    );
  }, context: 'markAttemptFailed');

  Future<void> retryFailed() => guard(
    () =>
        (database.update(
          database.printQueueTable,
        )..where((q) => q.status.equals(PrintJobStatus.failed.name))).write(
          PrintQueueTableCompanion(
            status: Value(PrintJobStatus.pending.name),
            attempts: const Value(0),
          ),
        ),
    context: 'retryFailed',
  );

  Future<void> discard(int id) => guard(
    () => (database.delete(
      database.printQueueTable,
    )..where((q) => q.id.equals(id))).go(),
    context: 'discard',
  );

  static Uint8List _withoutDrawerPulse(Uint8List payload) =>
      Uint8List.fromList(EscPosReceiptRenderer.withoutDrawerPulse(payload));

  /// Leaves the queue as a new run of the app needs it: what was printed, and
  /// what belongs to a voided sale, deleted; and what is still waiting with
  /// no drawer pulse, whatever its attempts — the customer who paid is gone
  /// (BR-94, decided 2026-12-11).
  Future<void> tidyAtStart() => transaction(() async {
    await (database.delete(database.printQueueTable)..where(
          (q) =>
              q.status.equals(PrintJobStatus.printed.name) | _ofVoidedSale(q),
        ))
        .go();
    final waiting = await database.select(database.printQueueTable).get();
    for (final row in waiting) {
      await (database.update(
        database.printQueueTable,
      )..where((q) => q.id.equals(row.id))).write(
        PrintQueueTableCompanion(
          payload: Value(_withoutDrawerPulse(row.payload)),
        ),
      );
    }
  }, context: 'tidyAtStart');
}
