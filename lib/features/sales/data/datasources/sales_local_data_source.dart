import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/boleta/boleta.dart';
import 'package:licoreria_system/core/boleta/boleta_book.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/datasources/base_local_data_source.dart';
import 'package:licoreria_system/core/datasources/boleta_local_data_source.dart';
import 'package:licoreria_system/core/datasources/cash_session_local_data_source.dart';
import 'package:licoreria_system/core/datasources/inventory_local_data_source.dart';
import 'package:licoreria_system/core/datasources/tab_local_data_source.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/core/tab/tab_customer.dart';
import 'package:licoreria_system/core/utils/business_day.dart';
import 'package:licoreria_system/core/utils/clock.dart';
import 'package:licoreria_system/core/utils/id_generator.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/core/utils/search_text.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/data/datasources/sales_outbox_serializer.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart_line.dart';
import 'package:licoreria_system/features/sales/domain/entities/deposit_charge.dart';
import 'package:licoreria_system/features/sales/domain/entities/packaging_deposit.dart';
import 'package:licoreria_system/features/sales/domain/entities/recorded_sale.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_line.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_status.dart';
import 'package:licoreria_system/features/sales/domain/entities/sellable_packaging.dart';
import 'package:licoreria_system/features/sales/domain/entities/selling_status.dart';
import 'package:licoreria_system/features/sales/domain/entities/session_sales.dart';

/// Reads what the counter sells, records a sale and voids one — F1 to F3,
/// F7; BR-21, BR-24.
///
/// **It reads the catalog and cash tables with its own queries.** The catalog
/// and cash features have entities for those rows, but a feature does not
/// import another (CLAUDE.md, Architecture); the tables are shared through
/// `core/`, so this reads the columns it needs and builds the sales entities.
/// For the same reason the open session and the cash movements go through
/// [CashSessionLocalDataSource], in `core/`, which names the cash types.
///
/// **One transaction per sale (BR-21)**: the sale, its lines, its deposit
/// lines, its payments, its stock movements, the cash movement, the charge on
/// the customer's tab and every outbox row commit together or not at all. Stock movements go through
/// [InventoryLocalDataSource], the one writer of movements, which joins this
/// transaction.
@lazySingleton
class SalesLocalDataSource extends BaseLocalDataSource {
  const SalesLocalDataSource(
    super.database,
    this._clock,
    this._outbox,
    this._inventory,
    this._sessions,
    this._boletas,
    this._tab,
  );

  final Clock _clock;
  final OutboxWriter _outbox;
  final InventoryLocalDataSource _inventory;

  /// The open session and the `sale` cash movement, shared with the cash
  /// feature (PR #10 review, suggestion 2).
  final CashSessionLocalDataSource _sessions;

  /// The Boleta book, shared with the close and its summary (BR-41 to BR-43).
  final BoletaLocalDataSource _boletas;

  /// The customers' tabs, shared with the customers feature (BR-80 to BR-84).
  final TabLocalDataSource _tab;

  /// `sales.issued_document`.
  static const String _noDocument = 'none';
  static const String _boleta = 'boleta';

  /// `stock_movements.type` and `reference_type` for everything a sale moves.
  static const String _sale = 'sale';

  /// The same for a void's reversals: one spelling in every table that
  /// records it (`01-data-model.md`, `stock_movements`).
  static const String _void = 'void';

  /// Re-read on any write to the four tables it joins; the repository
  /// deduplicates what comes out (ADR-0033).
  Stream<List<SellablePackaging>> watchSellablePackagings() {
    return database
        .watchTables({
          database.productsTable,
          database.packagingsTable,
          database.packagingReturnablesTable,
        })
        .asyncMap((_) => _readSellablePackagings());
  }

  Future<List<SellablePackaging>> _readSellablePackagings() =>
      database.transaction(_querySellablePackagings);

  /// The sellable packagings, read in whatever transaction the caller is in.
  Future<List<SellablePackaging>> _querySellablePackagings() async {
    final deposits = await _readDeposits();
    final rows = await database.customSelect('''
          SELECT p.id AS product_id, p.name AS product_name,
                 p.is_chillable, p.average_cost, p.current_stock,
                 p.reorder_level,
                 k.id AS packaging_id, k.name AS packaging_name, k.factor,
                 k.barcode, k.price, k.chilled_surcharge, k.is_default
          FROM packagings k
          JOIN products p ON p.id = k.product_id
          WHERE p.is_active = 1 AND p.deleted_at IS NULL
            AND p.is_returnable = 0
            AND k.is_active = 1 AND k.deleted_at IS NULL
            AND k.type <> 'purchase'
          ORDER BY p.id, k.factor
        ''').get();
    final packagings = [
      for (final row in rows)
        SellablePackaging(
          productId: row.read<String>('product_id'),
          productName: row.read<String>('product_name'),
          packagingId: row.read<String>('packaging_id'),
          packagingName: row.read<String>('packaging_name'),
          factor: row.read<int>('factor'),
          barcode: row.read<String?>('barcode'),
          price: row.read<int>('price'),
          chilledSurcharge: row.read<int?>('chilled_surcharge') ?? 0,
          isChillable: row.read<bool>('is_chillable'),
          isDefault: row.read<bool>('is_default'),
          averageCost: row.read<int>('average_cost'),
          currentStock: row.read<int>('current_stock'),
          reorderLevel: row.read<int>('reorder_level'),
          deposits: deposits[row.read<String>('packaging_id')] ?? const [],
        ),
    ];
    // Each product's packagings stay together and by factor.
    return SearchText.alphabetical(packagings, textOf: (p) => p.productName);
  }

  /// The returnables each packaging carries, keyed by packaging id. The
  /// deposit is the price of the returnable's packaging of factor 1 (BR-30).
  Future<Map<String, List<PackagingDeposit>>> _readDeposits() async {
    final rows = await database.customSelect('''
      SELECT l.packaging_id, l.quantity,
             r.id AS returnable_id, r.name AS returnable_name, r.average_cost,
             rk.id AS returnable_packaging_id,
             rk.name AS returnable_packaging_name, rk.price AS deposit
      FROM packaging_returnables l
      JOIN products r ON r.id = l.returnable_product_id
                     AND r.is_active = 1 AND r.deleted_at IS NULL
      JOIN packagings rk ON rk.product_id = r.id AND rk.factor = 1
                        AND rk.is_active = 1 AND rk.deleted_at IS NULL
      WHERE l.deleted_at IS NULL
      ORDER BY l.created_at, l.id
    ''').get();
    final deposits = <String, List<PackagingDeposit>>{};
    for (final row in rows) {
      (deposits[row.read<String>('packaging_id')] ??= []).add(
        PackagingDeposit(
          returnableProductId: row.read<String>('returnable_id'),
          returnablePackagingId: row.read<String>('returnable_packaging_id'),
          returnableName: row.read<String>('returnable_name'),
          returnablePackagingName: row.read<String>(
            'returnable_packaging_name',
          ),
          quantity: row.read<int>('quantity'),
          deposit: row.read<int?>('deposit') ?? 0,
          averageCost: row.read<int>('average_cost'),
        ),
      );
    }
    return deposits;
  }

  /// BR-20 and BR-76, as of each emission. A screen left open past the cutoff
  /// does not re-read on its own; [recordSale] checks again inside its
  /// transaction, which is the check that counts.
  Stream<SellingStatus> watchSellingStatus() {
    return database
        .watchTables({database.cashSessionsTable, database.storeTable})
        .asyncMap(
          (_) => database.transaction(() async {
            final session = await _sessions.openSession();
            if (session == null) return const SellingStatus.noOpenSession();
            final cutoff = await _sessions.cutoffMinutes();
            if (BusinessDay.isEarlierDay(
              session.openedAt,
              _now(),
              cutoffMinutes: cutoff,
            )) {
              return SellingStatus.earlierDaySession(
                businessDay: BusinessDay.of(
                  session.openedAt,
                  cutoffMinutes: cutoff,
                ),
                daysBehind: BusinessDay.daysBetween(
                  session.openedAt,
                  _now(),
                  cutoffMinutes: cutoff,
                ),
              );
            }
            return const SellingStatus.open();
          }),
        );
  }

  /// See `SalesRepository.watchBoletaBook`.
  Stream<BoletaBook> watchBoletaBook() => database
      .watchTables({
        database.salesTable,
        database.cashSessionsTable,
        database.parametersTable,
      })
      .asyncMap((_) => database.transaction(_boletas.book));

  /// See `SalesRepository.watchTabCustomers`.
  Stream<List<TabCustomer>> watchTabCustomers() => database
      .watchTables({database.customersTable})
      .asyncMap((_) => _tab.tabCustomers());

  /// Records the sale — see the class comment and `SalesRepository.recordSale`.
  Future<RecordedSale> recordSale({
    required Cart cart,
    required List<SalePayment> payments,
    required String userId,
    required Boleta? boleta,
    required String? customerId,
  }) => transaction(() async {
    // INV-10, where `04-invariants.md` puts it: inside the transaction. The
    // use case refuses the same thing first, with a message under the field;
    // this is the guard for a caller that skipped it.
    final paid = payments.fold(0, (total, p) => total + p.amount);
    if (paid != cart.total) {
      throw const AppError.validation(
        message: SalesStrings.paymentsDoNotBalance,
        code: 'INV-10',
        context: 'recordSale',
      );
    }
    final session = await _sessions.openSession();
    if (session == null) {
      throw const AppError.business(
        message: SalesStrings.noOpenSession,
        code: 'BR-20',
        context: 'recordSale',
      );
    }
    if (await _sessions.isFromEarlierDay(session)) {
      throw const AppError.business(
        message: SalesStrings.earlierDaySession,
        code: 'BR-76',
        context: 'recordSale',
      );
    }
    // PR #10 review, B1: the cart was built from an earlier read of the
    // catalog. What is recorded is the catalog as it is now, cost included;
    // a line no longer sold, or charging other than the cart showed, stops
    // the sale instead.
    final current = await _currentCart(cart);
    if (boleta != null) {
      await _boletas.requireUsable(boleta, context: 'recordSale');
      await _boletas.requireIdNumber(
        boleta,
        total: current.total,
        context: 'recordSale',
      );
    }
    final onTab = SalePayment.tabPartOf(payments);
    if (onTab > 0) {
      await _tab.requireTabAllowed(customerId, context: 'recordSale');
    }

    final now = _now();
    final sale = await database
        .into(database.salesTable)
        .insertReturning(
          SalesTableCompanion.insert(
            id: Value(IdGenerator.newId()),
            receiptNumber: await _nextReceiptNumber(),
            cashSessionId: session.id,
            occurredAt: now,
            // Discount is switched off (BR-26): subtotal and total agree.
            subtotal: current.total,
            total: current.total,
            customerId: Value(onTab > 0 ? customerId : null),
            issuedDocument: Value(boleta == null ? _noDocument : _boleta),
            documentSeries: Value(boleta?.series),
            documentNumber: Value(boleta?.number),
            customerIdNumber: Value(boleta?.customerIdNumber),
            boletaRecordedAt: Value(boleta == null ? null : now),
            userId: userId,
            createdAt: now,
            updatedAt: now,
          ),
        );
    await _outbox.write(
      entity: 'sales',
      entityId: sale.id,
      operation: 'insert',
      payload: SalesOutboxSerializer.sale(sale),
    );

    for (final line in current.lines) {
      await _insertLine(_lineCompanion(sale.id, line, now));
      await _inventory.recordMovement(
        productId: line.packaging.productId,
        type: _sale,
        baseQuantity: -line.baseQuantity,
        packagingId: line.packaging.packagingId,
        packagingQuantity: line.quantity,
        referenceType: _sale,
        referenceId: sale.id,
        occurredAt: now,
      );
    }

    for (final charge in current.depositCharges) {
      if (charge.charged > 0) {
        await _insertLine(_depositCompanion(sale.id, charge, now));
      }
      // BR-32: returnable stock counts the empties on hand. The empties she
      // received come in; the deposits charged move nothing.
      if (charge.exchanged > 0) {
        await _inventory.recordMovement(
          productId: charge.deposit.returnableProductId,
          type: _sale,
          baseQuantity: charge.exchanged,
          packagingId: charge.deposit.returnablePackagingId,
          packagingQuantity: charge.exchanged,
          referenceType: _sale,
          referenceId: sale.id,
          occurredAt: now,
        );
      }
    }

    for (final payment in payments) {
      final row = await database
          .into(database.salePaymentsTable)
          .insertReturning(
            SalePaymentsTableCompanion.insert(
              id: Value(IdGenerator.newId()),
              saleId: sale.id,
              method: payment.method.name,
              amount: payment.amount,
              createdAt: now,
              updatedAt: now,
            ),
          );
      await _outbox.write(
        entity: 'sale_payments',
        entityId: row.id,
        operation: 'insert',
        payload: SalesOutboxSerializer.salePayment(row),
      );
    }

    // Only cash reaches the drawer (BR-71): one movement for the cash part,
    // none when the sale was paid otherwise.
    final cash = SalePayment.cashPartOf(payments);
    if (cash > 0) {
      await _sessions.recordSale(
        sessionId: session.id,
        saleId: sale.id,
        amount: cash,
        userId: userId,
        occurredAt: now,
      );
    }

    // What was not paid is owed (BR-81): no cash, one charge on the tab.
    if (onTab > 0) {
      await _tab.recordCharge(
        customerId: customerId!,
        amount: onTab,
        userId: userId,
        occurredAt: now,
        saleId: sale.id,
      );
    }

    return RecordedSale(
      id: sale.id,
      receiptNumber: sale.receiptNumber,
      total: sale.total,
      occurredAt: sale.occurredAt,
    );
  }, context: 'recordSale');

  SaleLinesTableCompanion _lineCompanion(
    String saleId,
    CartLine line,
    int now,
  ) => SaleLinesTableCompanion.insert(
    id: Value(IdGenerator.newId()),
    saleId: saleId,
    productId: line.packaging.productId,
    packagingId: line.packaging.packagingId,
    productName: line.packaging.productName,
    packagingName: line.packaging.packagingName,
    factor: line.packaging.factor,
    packagingQuantity: line.quantity,
    baseQuantity: line.baseQuantity,
    unitPrice: line.packaging.price,
    isChilled: Value(line.appliedChilledSurcharge > 0),
    appliedChilledSurcharge: Value(line.appliedChilledSurcharge),
    subtotal: line.subtotal,
    baseUnitCost: line.packaging.averageCost,
    createdAt: now,
    updatedAt: now,
  );

  /// A deposit line: the returnable's packaging of factor 1, one per type
  /// (BR-35), for the deposits charged.
  SaleLinesTableCompanion _depositCompanion(
    String saleId,
    DepositCharge charge,
    int now,
  ) => SaleLinesTableCompanion.insert(
    id: Value(IdGenerator.newId()),
    saleId: saleId,
    productId: charge.deposit.returnableProductId,
    packagingId: charge.deposit.returnablePackagingId,
    productName: charge.deposit.returnableName,
    packagingName: charge.deposit.returnablePackagingName,
    factor: 1,
    packagingQuantity: charge.charged,
    baseQuantity: charge.charged,
    unitPrice: charge.deposit.deposit,
    subtotal: charge.subtotal,
    baseUnitCost: charge.deposit.averageCost,
    isReturnableLine: const Value(true),
    createdAt: now,
    updatedAt: now,
  );

  Future<void> _insertLine(SaleLinesTableCompanion companion) async {
    final row = await database
        .into(database.saleLinesTable)
        .insertReturning(companion);
    await _outbox.write(
      entity: 'sale_lines',
      entityId: row.id,
      operation: 'insert',
      payload: SalesOutboxSerializer.saleLine(row),
    );
  }

  /// [cart] with each packaging as the catalog has it now. Refuses a line
  /// whose packaging is no longer sold, or no longer charges what the cart
  /// showed: the price is the one at checkout (decided 2026-12-11), and the
  /// screen shows a change as soon as the catalog emits it, so a refusal here
  /// means it changed while she was charging.
  Future<Cart> _currentCart(Cart cart) async {
    final catalog = {
      for (final packaging in await _querySellablePackagings())
        packaging.packagingId: packaging,
    };
    return Cart(
      lines: [
        for (final line in cart.lines)
          line.copyWith(packaging: _currentPackaging(catalog, line)),
      ],
    );
  }

  SellablePackaging _currentPackaging(
    Map<String, SellablePackaging> catalog,
    CartLine line,
  ) {
    final name = {'name': line.packaging.productName};
    final current = catalog[line.packaging.packagingId];
    if (current == null) {
      throw AppError.business(
        message: AppStrings.replace(SalesStrings.noLongerSold, name),
        code: 'unavailable',
        context: 'recordSale',
      );
    }
    if (!current.chargesTheSameAs(line.packaging)) {
      throw AppError.business(
        message: AppStrings.replace(SalesStrings.priceChanged, name),
        code: 'price-changed',
        context: 'recordSale',
      );
    }
    return current;
  }

  /// INV-12: `MAX + 1` inside the transaction, so two sales never take the
  /// same number; the `UNIQUE` constraint backs it. A voided sale keeps its
  /// number (BR-25), so the maximum counts every sale.
  Future<int> _nextReceiptNumber() async {
    final row = await database
        .customSelect(
          'SELECT COALESCE(MAX(receipt_number), 0) + 1 AS next FROM sales',
        )
        .getSingle();
    return row.read<int>('next');
  }

  // ------------------------------------------------------------ Sales list

  /// The open session's sales — see `SalesRepository.watchSessionSales`.
  /// Re-read on any write to the tables it reads; the repository
  /// deduplicates what comes out (ADR-0033).
  Stream<SessionSales?> watchSessionSales() {
    return database
        .watchTables({
          database.salesTable,
          database.saleLinesTable,
          database.salePaymentsTable,
          database.cashSessionsTable,
          database.cashMovementsTable,
          database.usersTable,
          database.customersTable,
        })
        .asyncMap(
          (_) => database.transaction(() async {
            final session = await _sessions.openSession();
            if (session == null) return null;
            return SessionSales(
              sales: await _readSessionSales(session.id),
              expectedCash: await _sessions.expectedCash(session),
            );
          }),
        );
  }

  Future<List<Sale>> _readSessionSales(String sessionId) async {
    final session = Variable<String>(sessionId);
    final lines = <String, List<SaleLine>>{};
    final lineRows = await database
        .customSelect(
          '''
          SELECT l.sale_id, l.product_name, l.packaging_name,
                 l.packaging_quantity, l.unit_price,
                 l.applied_chilled_surcharge, l.subtotal, l.is_returnable_line
          FROM sale_lines l
          JOIN sales s ON s.id = l.sale_id
          WHERE s.cash_session_id = ? AND l.deleted_at IS NULL
          ORDER BY l.rowid
          ''',
          variables: [session],
        )
        .get();
    for (final row in lineRows) {
      (lines[row.read<String>('sale_id')] ??= []).add(
        SaleLine(
          productName: row.read<String>('product_name'),
          packagingName: row.read<String>('packaging_name'),
          packagingQuantity: row.read<int>('packaging_quantity'),
          unitPrice: row.read<int>('unit_price'),
          appliedChilledSurcharge: row.read<int>('applied_chilled_surcharge'),
          subtotal: row.read<int>('subtotal'),
          isReturnableLine: row.read<bool>('is_returnable_line'),
        ),
      );
    }

    final payments = <String, List<SalePayment>>{};
    final paymentRows = await database
        .customSelect(
          '''
          SELECT p.sale_id, p.method, p.amount
          FROM sale_payments p
          JOIN sales s ON s.id = p.sale_id
          WHERE s.cash_session_id = ? AND p.deleted_at IS NULL
          ORDER BY p.rowid
          ''',
          variables: [session],
        )
        .get();
    for (final row in paymentRows) {
      (payments[row.read<String>('sale_id')] ??= []).add(
        SalePayment(
          method: PaymentMethod.values.byName(row.read<String>('method')),
          amount: row.read<int>('amount'),
        ),
      );
    }

    final saleRows = await database
        .customSelect(
          '''
          SELECT s.id, s.receipt_number, s.occurred_at, s.total, s.status,
                 s.user_id, u.name AS user_name, s.void_reason, s.voided_at,
                 v.name AS voided_by_name, s.issued_document,
                 s.document_series, s.document_number, s.customer_id_number,
                 c.name AS customer_name
          FROM sales s
          JOIN users u ON u.id = s.user_id
          LEFT JOIN customers c ON c.id = s.customer_id
          LEFT JOIN users v ON v.id = s.voided_by_user_id
          WHERE s.cash_session_id = ? AND s.deleted_at IS NULL
          ORDER BY s.receipt_number DESC
          ''',
          variables: [session],
        )
        .get();
    return [
      for (final row in saleRows)
        Sale(
          id: row.read<String>('id'),
          receiptNumber: row.read<int>('receipt_number'),
          occurredAt: row.read<int>('occurred_at'),
          total: row.read<int>('total'),
          status: SaleStatus.values.byName(row.read<String>('status')),
          userId: row.read<String>('user_id'),
          userName: row.read<String>('user_name'),
          lines: lines[row.read<String>('id')] ?? const [],
          payments: payments[row.read<String>('id')] ?? const [],
          customerName: row.read<String?>('customer_name'),
          voidReason: row.read<String?>('void_reason'),
          voidedAt: row.read<int?>('voided_at'),
          voidedByName: row.read<String?>('voided_by_name'),
          boleta: row.read<String>('issued_document') == _boleta
              ? Boleta(
                  series: row.read<String>('document_series'),
                  number: row.read<String>('document_number'),
                  customerIdNumber: row.read<String?>('customer_id_number'),
                )
              : null,
        ),
    ];
  }

  // ---------------------------------------------------------------- Boleta

  /// See `SalesRepository.saveBoleta`. It moves no money and no stock, so a
  /// session from an earlier business day still takes it (BR-76 is about
  /// what does).
  Future<void> saveBoleta({required String saleId, required Boleta? boleta}) =>
      transaction(() async {
        const context = 'saveBoleta';
        final sale =
            await (database.select(database.salesTable)
                  ..where((s) => s.id.equals(saleId) & s.deletedAt.isNull()))
                .getSingleOrNull();
        if (sale == null) {
          throw const AppError.business(
            message: SalesStrings.saleNotFound,
            code: 'not-found',
            context: context,
          );
        }
        final session = await _sessions.openSession();
        if (session == null || sale.cashSessionId != session.id) {
          throw const AppError.business(
            message: SalesStrings.boletaOnlyOpenSession,
            code: 'BR-41',
            context: context,
          );
        }
        if (sale.status == SaleStatus.voided.name) {
          throw const AppError.business(
            message: SalesStrings.boletaNotOnVoided,
            code: 'BR-41',
            context: context,
          );
        }
        if (boleta != null) {
          await _boletas.requireUsable(
            boleta,
            context: context,
            exceptSaleId: saleId,
          );
          await _boletas.requireIdNumber(
            boleta,
            total: sale.total,
            context: context,
          );
        }
        final now = _now();
        // Correcting the number or the DNI does not take up another book, so it
        // keeps its moment (BR-41).
        final sameSeries = boleta?.series == sale.documentSeries;
        await (database.update(
          database.salesTable,
        )..where((s) => s.id.equals(saleId))).write(
          SalesTableCompanion(
            issuedDocument: Value(boleta == null ? _noDocument : _boleta),
            documentSeries: Value(boleta?.series),
            documentNumber: Value(boleta?.number),
            customerIdNumber: Value(boleta?.customerIdNumber),
            boletaRecordedAt: Value(
              boleta == null
                  ? null
                  : (sameSeries ? sale.boletaRecordedAt : now),
            ),
            updatedAt: Value(now),
          ),
        );
        final saved = await (database.select(
          database.salesTable,
        )..where((s) => s.id.equals(saleId))).getSingle();
        await _outbox.write(
          entity: 'sales',
          entityId: saleId,
          operation: 'update',
          payload: SalesOutboxSerializer.sale(saved),
        );
      }, context: 'saveBoleta');

  // ------------------------------------------------------------------ Void

  /// Voids a sale — see `SalesRepository.voidSale`. Every rule is checked
  /// here, against the stored rows, whatever the caller checked before (PR
  /// #11 review, suggestions 3 and 4): who may void it (BR-110) and that there
  /// is a reason (INV-13, whose `CHECK` only refuses a `NULL`).
  Future<void> voidSale({
    required String saleId,
    required String reason,
    required String userId,
    required bool mayVoidOthers,
    required bool allowOverdraw,
  }) => transaction(() async {
    if (reason.trim().isEmpty) {
      throw const AppError.validation(
        message: SalesStrings.voidReasonRequired,
        code: 'INV-13',
        context: 'voidSale',
      );
    }
    final sale =
        await (database.select(database.salesTable)
              ..where((s) => s.id.equals(saleId) & s.deletedAt.isNull()))
            .getSingleOrNull();
    if (sale == null) {
      throw const AppError.business(
        message: SalesStrings.saleNotFound,
        code: 'not-found',
        context: 'voidSale',
      );
    }
    if (sale.status == SaleStatus.voided.name) {
      throw AppError.business(
        message: AppStrings.replace(SalesStrings.alreadyVoided, {
          'number': '${sale.receiptNumber}',
        }),
        code: 'BR-24',
        context: 'voidSale',
      );
    }
    if (sale.userId != userId && !mayVoidOthers) {
      throw const AppError.business(
        message: SalesStrings.cannotVoidOthers,
        code: 'BR-110',
        context: 'voidSale',
      );
    }
    final session = await _sessions.openSession();
    if (session == null) {
      throw const AppError.business(
        message: SalesStrings.voidOnlyOpenSession,
        code: 'BR-20',
        context: 'voidSale',
      );
    }
    if (sale.cashSessionId != session.id) {
      throw const AppError.business(
        message: SalesStrings.voidOnlyOpenSession,
        code: 'BR-24',
        context: 'voidSale',
      );
    }
    // As for a cash movement: only a close may touch a session from an
    // earlier business day.
    if (await _sessions.isFromEarlierDay(session)) {
      throw const AppError.business(
        message: SalesStrings.cannotVoidEarlierDay,
        code: 'BR-76',
        context: 'voidSale',
      );
    }

    final payments = [
      for (final row in await (database.select(
        database.salePaymentsTable,
      )..where((p) => p.saleId.equals(saleId) & p.deletedAt.isNull())).get())
        SalePayment(
          method: PaymentMethod.values.byName(row.method),
          amount: row.amount,
        ),
    ];
    final cash = SalePayment.cashPartOf(payments);
    // Decided 2026-12-11: a refund larger than the expected cash is
    // confirmed first, as a withdrawal is (BR-77). The dialog asks before
    // sending; this is the guard for a drawer that changed meanwhile.
    if (!allowOverdraw) {
      if (await _sessions.expectedCashIfShort(session, cash)
          case final expected?) {
        throw AppError.business(
          message: AppStrings.replace(SalesStrings.voidOverdrawWarning, {
            'expected': Money.format(expected),
            'amount': Money.format(cash),
          }),
          code: 'BR-77',
          context: 'voidSale',
        );
      }
    }

    final now = _now();
    // F7 step 4: every movement the sale made, reversed — the merchandise
    // back in, the empties she received back out (BR-32).
    final movements =
        await (database.select(database.stockMovementsTable)..where(
              (m) =>
                  m.referenceType.equals(_sale) &
                  m.referenceId.equals(saleId) &
                  m.deletedAt.isNull(),
            ))
            .get();
    for (final movement in movements) {
      await _inventory.recordMovement(
        productId: movement.productId,
        type: _void,
        baseQuantity: -movement.baseQuantity,
        packagingId: movement.packagingId,
        packagingQuantity: movement.packagingQuantity,
        referenceType: _void,
        referenceId: saleId,
        occurredAt: now,
      );
    }

    await (database.update(
      database.salesTable,
    )..where((s) => s.id.equals(saleId))).write(
      SalesTableCompanion(
        status: Value(SaleStatus.voided.name),
        voidReason: Value(reason),
        voidedAt: Value(now),
        voidedByUserId: Value(userId),
        updatedAt: Value(now),
      ),
    );
    final voided = await (database.select(
      database.salesTable,
    )..where((s) => s.id.equals(saleId))).getSingle();
    await _outbox.write(
      entity: 'sales',
      entityId: saleId,
      operation: 'update',
      payload: SalesOutboxSerializer.sale(voided),
    );

    // Only the cash part leaves the drawer (BR-71). Yape, Plin and card are
    // given back outside the system (decided 2026-12-11).
    if (cash > 0) {
      await _sessions.recordVoid(
        sessionId: session.id,
        saleId: saleId,
        amount: cash,
        reason: reason,
        userId: userId,
        occurredAt: now,
      );
    }
    // The tab part was never paid: the debt goes, and if the customer paid it
    // since, the balance is in their favour (BR-24).
    await _tab.voidSaleCharge(
      saleId: saleId,
      reason: reason,
      userId: userId,
      occurredAt: now,
    );
  }, context: 'voidSale');

  int _now() => _clock.now().millisecondsSinceEpoch;
}
