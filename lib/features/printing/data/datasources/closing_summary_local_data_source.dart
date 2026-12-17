import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/database/store_cutoff.dart';
import 'package:licoreria_system/core/datasources/base_local_data_source.dart';
import 'package:licoreria_system/core/datasources/boleta_local_data_source.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/core/utils/business_day.dart';
import 'package:licoreria_system/features/printing/constants/printing_strings.dart';
import 'package:licoreria_system/features/printing/domain/entities/closing_summary.dart';
import 'package:licoreria_system/features/printing/domain/entities/receipt.dart';

/// Reads a closed cash session as its closing summary — BR-74.
///
/// Its own queries over the shared tables, as `PrintQueueLocalDataSource` does
/// for a sale: a feature never imports another (CLAUDE.md, Architecture). What
/// was sold comes from `sale_lines`, never from `products` (prohibition 9),
/// and the expected amount and the variance are the ones stored at the close.
@lazySingleton
class ClosingSummaryLocalDataSource extends BaseLocalDataSource {
  const ClosingSummaryLocalDataSource(super.database, this._boletas);

  final BoletaLocalDataSource _boletas;

  // `cash_movements.type`, the values with a line of their own.
  static const String _sale = 'sale';
  static const String _void = 'void';
  static const String _cashDeposit = 'cash_deposit';
  static const String _externalWithdrawal = 'external_withdrawal';
  static const String _withdrawal = 'withdrawal';
  static const String _returnableRefund = 'returnable_refund';
  static const String _tabPayment = 'tab_payment';
  static const Set<String> _listed = {
    _sale,
    _tabPayment,
    _void,
    _cashDeposit,
    _externalWithdrawal,
    _withdrawal,
    _returnableRefund,
  };

  /// The close of [sessionId], or the latest one when it is `null`. Refused
  /// when there is none.
  Future<ClosingSummary> read({
    required String? sessionId,
    required bool reprint,
  }) => transaction(() async {
    final session = await database
        .customSelect(
          'SELECT s.*, o.name AS opened_by, c.name AS closed_by '
          'FROM cash_sessions s '
          'JOIN users o ON o.id = s.opened_by_user_id '
          'JOIN users c ON c.id = s.closed_by_user_id '
          "WHERE s.status = 'closed' AND s.deleted_at IS NULL "
          'AND (?1 IS NULL OR s.id = ?1) '
          'ORDER BY s.closed_at DESC, s.rowid DESC LIMIT 1',
          variables: [Variable<String>(sessionId)],
        )
        .getSingleOrNull();
    if (session == null) {
      throw const AppError.business(
        message: PrintingStrings.closeNotFound,
        code: 'not-found',
        context: 'readClosingSummary',
      );
    }
    final id = Variable<String>(session.read<String>('id'));

    final sales = await database
        .customSelect(
          "SELECT COALESCE(SUM(status = 'completed'), 0) AS completed, "
          "COALESCE(SUM(status = 'voided'), 0) AS voided, "
          "COALESCE(SUM(CASE WHEN status = 'completed' THEN discount END), 0) "
          'AS discounts '
          'FROM sales WHERE cash_session_id = ? AND deleted_at IS NULL',
          variables: [id],
        )
        .getSingle();
    final sold = await database
        .customSelect(
          'SELECT COALESCE(SUM(CASE WHEN l.is_returnable_line = 0 '
          'THEN l.subtotal END), 0) AS merchandise, '
          'COALESCE(SUM(CASE WHEN l.is_returnable_line = 1 '
          'THEN l.subtotal END), 0) AS deposits '
          'FROM sale_lines l JOIN sales s ON s.id = l.sale_id '
          "WHERE s.cash_session_id = ? AND s.status = 'completed' "
          'AND s.deleted_at IS NULL AND l.deleted_at IS NULL',
          variables: [id],
        )
        .getSingle();
    final paymentRows = await database
        .customSelect(
          'SELECT p.method, SUM(p.amount) AS amount '
          'FROM sale_payments p JOIN sales s ON s.id = p.sale_id '
          "WHERE s.cash_session_id = ? AND s.status = 'completed' "
          'AND s.deleted_at IS NULL AND p.deleted_at IS NULL '
          'GROUP BY p.method',
          variables: [id],
        )
        .get();
    final paid = _byMethod(paymentRows);
    final tabPaymentRows = await database
        .customSelect(
          'SELECT method, SUM(amount) AS amount FROM tab_movements '
          "WHERE cash_session_id = ? AND type = 'payment' "
          'AND voided_at IS NULL AND deleted_at IS NULL GROUP BY method',
          variables: [id],
        )
        .get();
    final tabPaid = _byMethod(tabPaymentRows);
    final movements = await database
        .customSelect(
          'SELECT type, amount, reason FROM cash_movements '
          'WHERE cash_session_id = ? AND deleted_at IS NULL '
          'ORDER BY occurred_at, rowid',
          variables: [id],
        )
        .get();

    int totalWhere(bool Function(String type) matches) => movements
        .where((row) => matches(row.read<String>('type')))
        .fold(0, (total, row) => total + row.read<int>('amount'));
    List<ClosingMovement> listOf(String type) => [
      for (final row in movements)
        if (row.read<String>('type') == type)
          ClosingMovement(
            // Never null on these three: INV-16's CHECK.
            reason: row.read<String>('reason'),
            amount: row.read<int>('amount'),
          ),
    ];

    final openedAt = session.read<int>('opened_at');
    return ClosingSummary(
      businessDay: BusinessDay.of(
        openedAt,
        cutoffMinutes: await database.readCutoffMinutes(),
      ),
      openedAt: openedAt,
      openedBy: session.read<String>('opened_by'),
      closedAt: session.read<int>('closed_at'),
      closedBy: session.read<String>('closed_by'),
      completedSales: sales.read<int>('completed'),
      voidedSales: sales.read<int>('voided'),
      merchandise: sold.read<int>('merchandise'),
      deposits: sold.read<int>('deposits'),
      discounts: sales.read<int>('discounts'),
      payments: [
        for (final method in PaymentMethod.values)
          ReceiptPayment(method: method, amount: paid[method] ?? 0),
      ],
      tabPayments: [
        for (final method in PaymentMethod.settling)
          if (tabPaid[method] case final amount?)
            ReceiptPayment(method: method, amount: amount),
      ],
      openingFloat: session.read<int>('opening_float'),
      cashSales: totalWhere((type) => type == _sale),
      cashTabPayments: totalWhere((type) => type == _tabPayment),
      voids: totalWhere((type) => type == _void),
      cashDeposits: listOf(_cashDeposit),
      externalWithdrawals: listOf(_externalWithdrawal),
      withdrawals: listOf(_withdrawal),
      returnableRefunds: totalWhere((type) => type == _returnableRefund),
      otherMovements: totalWhere((type) => !_listed.contains(type)),
      expectedAmount: session.read<int>('expected_amount'),
      countedAmount: session.read<int>('counted_amount'),
      variance: session.read<int>('variance'),
      notes: session.read<String?>('notes'),
      undocumented: await _boletas.undocumentedSales(
        session.read<String>('id'),
        threshold: session.read<int?>('consolidated_boleta_threshold'),
      ),
      consolidatedBoleta:
          session.read<String?>('consolidated_boleta_number') == null
          ? null
          : '${session.read<String>('consolidated_boleta_series')}-'
                '${session.read<String>('consolidated_boleta_number')}',
      isReprint: reprint,
    );
  }, context: 'readClosingSummary');

  static Map<PaymentMethod, int> _byMethod(List<QueryRow> rows) => {
    for (final row in rows)
      PaymentMethod.values.byName(row.read<String>('method')): row.read<int>(
        'amount',
      ),
  };
}
