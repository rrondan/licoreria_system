import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/datasources/base_local_data_source.dart';
import 'package:licoreria_system/core/datasources/inventory_local_data_source.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/business_day.dart';
import 'package:licoreria_system/core/utils/clock.dart';
import 'package:licoreria_system/core/utils/id_generator.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/data/datasources/sales_outbox_serializer.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart_line.dart';
import 'package:licoreria_system/features/sales/domain/entities/deposit_charge.dart';
import 'package:licoreria_system/features/sales/domain/entities/packaging_deposit.dart';
import 'package:licoreria_system/features/sales/domain/entities/payment_method.dart';
import 'package:licoreria_system/features/sales/domain/entities/recorded_sale.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';
import 'package:licoreria_system/features/sales/domain/entities/sellable_packaging.dart';
import 'package:licoreria_system/features/sales/domain/entities/selling_status.dart';

/// Reads what the counter sells and records a sale — F1 to F3, BR-21.
///
/// **It reads the catalog and cash tables with its own queries.** The catalog
/// and cash features have entities for those rows, but a feature does not
/// import another (CLAUDE.md, Architecture); the tables are shared through
/// `core/`, so this reads the columns it needs and builds the sales entities.
/// For the same reason the `sale` cash movement is written with SQL rather
/// than through the cash feature's enum.
///
/// **One transaction per sale (BR-21)**: the sale, its lines, its deposit
/// lines, its payments, its stock movements, the cash movement and every
/// outbox row commit together or not at all. Stock movements go through
/// [InventoryLocalDataSource], the one writer of movements, which joins this
/// transaction.
@lazySingleton
class SalesLocalDataSource extends BaseLocalDataSource {
  const SalesLocalDataSource(
    super.database,
    this._clock,
    this._outbox,
    this._inventory,
  );

  final Clock _clock;
  final OutboxWriter _outbox;
  final InventoryLocalDataSource _inventory;

  /// `stock_movements.type` and `reference_type` for everything a sale moves.
  static const String _sale = 'sale';

  /// `cash_movements.type` of a cash sale — the cash feature's
  /// `CashMovementType.sale`, spelled as stored.
  static const String _cashSale = 'sale';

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
      database.transaction(() async {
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
          ORDER BY p.name, k.factor
        ''').get();
        return [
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
      });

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
            final session = await _openSession();
            if (session == null) return const SellingStatus.noOpenSession();
            final cutoff = await _cutoffMinutes();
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

  /// Records the sale — see the class comment and `SalesRepository.recordSale`.
  Future<RecordedSale> recordSale({
    required Cart cart,
    required List<SalePayment> payments,
    required String userId,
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
    final session = await _openSession();
    if (session == null) {
      throw const AppError.business(
        message: SalesStrings.noOpenSession,
        code: 'BR-20',
        context: 'recordSale',
      );
    }
    if (await _isFromEarlierDay(session.openedAt)) {
      throw const AppError.business(
        message: SalesStrings.earlierDaySession,
        code: 'BR-76',
        context: 'recordSale',
      );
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
            subtotal: cart.total,
            total: cart.total,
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

    for (final line in cart.lines) {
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

    for (final charge in cart.depositCharges) {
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
    final cash = payments
        .where((p) => p.method == PaymentMethod.cash)
        .fold(0, (total, p) => total + p.amount);
    if (cash > 0) {
      await _insertCashMovement(
        sessionId: session.id,
        saleId: sale.id,
        amount: cash,
        userId: userId,
        now: now,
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

  Future<void> _insertCashMovement({
    required String sessionId,
    required String saleId,
    required int amount,
    required String userId,
    required int now,
  }) async {
    final id = IdGenerator.newId();
    await database.customInsert(
      'INSERT INTO cash_movements (id, cash_session_id, type, amount, sale_id, '
      'occurred_at, user_id, created_at, updated_at) '
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
      variables: [
        Variable<String>(id),
        Variable<String>(sessionId),
        const Variable<String>(_cashSale),
        Variable<int>(amount),
        Variable<String>(saleId),
        Variable<int>(now),
        Variable<String>(userId),
        Variable<int>(now),
        Variable<int>(now),
      ],
      updates: {database.cashMovementsTable},
    );
    // The same keys as the cash feature's own movement payload.
    await _outbox.write(
      entity: 'cash_movements',
      entityId: id,
      operation: 'insert',
      payload: {
        'id': id,
        'cashSessionId': sessionId,
        'type': _cashSale,
        'amount': amount,
        'saleId': saleId,
        'reason': null,
        'occurredAt': now,
        'userId': userId,
        'createdAt': now,
        'updatedAt': now,
        'deletedAt': null,
      },
    );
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

  Future<({String id, int openedAt})?> _openSession() async {
    final row = await database
        .customSelect(
          "SELECT id, opened_at FROM cash_sessions WHERE status = 'open' "
          'AND deleted_at IS NULL',
        )
        .getSingleOrNull();
    if (row == null) return null;
    return (id: row.read<String>('id'), openedAt: row.read<int>('opened_at'));
  }

  /// BR-76, by the store's cutoff hour (ADR-0030).
  Future<bool> _isFromEarlierDay(int openedAt) async =>
      BusinessDay.isEarlierDay(
        openedAt,
        _now(),
        cutoffMinutes: await _cutoffMinutes(),
      );

  Future<int> _cutoffMinutes() async {
    final store = await database.select(database.storeTable).getSingleOrNull();
    return store?.cutoffHour ?? BusinessDay.defaultCutoffMinutes;
  }

  int _now() => _clock.now().millisecondsSinceEpoch;
}
