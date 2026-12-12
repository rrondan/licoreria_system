import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/boleta/boleta.dart';
import 'package:licoreria_system/core/boleta/boleta_book.dart';
import 'package:licoreria_system/core/boleta/boleta_rules.dart';
import 'package:licoreria_system/core/boleta/undocumented_sales.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/constants/boleta_strings.dart';
import 'package:licoreria_system/core/datasources/base_local_data_source.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/money.dart';

/// The Boleta book as the database knows it — BR-41 to BR-43. Shared by the
/// sales, cash and printing features, as `CashSessionLocalDataSource` is.
///
/// Every method joins the transaction of whoever calls it.
@lazySingleton
class BoletaLocalDataSource extends BaseLocalDataSource {
  const BoletaLocalDataSource(super.database);

  static const String _documentThreshold = 'document_threshold';
  static const String _idNumberThreshold = 'id_number_threshold';

  /// Every Boleta recorded, on a sale or on a close. A voided sale's counts:
  /// its paper left the book all the same. `recorded_at` is when the row was
  /// last written, which is when the paper was recorded (BR-41, "recorded
  /// last"), not when the sale happened (audit of PR #16, S2).
  static const String _recorded =
      'SELECT document_series AS series, document_number AS number, '
      'updated_at AS recorded_at, receipt_number, id AS sale_id '
      "FROM sales WHERE issued_document = 'boleta' AND deleted_at IS NULL "
      'UNION ALL '
      'SELECT consolidated_boleta_series, consolidated_boleta_number, '
      'closed_at, NULL, NULL FROM cash_sessions '
      'WHERE consolidated_boleta_number IS NOT NULL AND deleted_at IS NULL';

  Future<BoletaBook> book() async {
    final last = await database
        .customSelect(
          'SELECT series, MAX(CAST(number AS INTEGER)) AS number '
          'FROM ($_recorded) WHERE series = (SELECT series '
          'FROM ($_recorded) ORDER BY recorded_at DESC LIMIT 1) '
          'GROUP BY series',
        )
        .getSingleOrNull();
    return BoletaBook(
      documentThreshold: await _parameter(_documentThreshold),
      idNumberThreshold: await _parameter(_idNumberThreshold),
      nextSeries: last?.read<String>('series'),
      nextNumber: last == null
          ? null
          : BoletaRules.formatNumber(last.read<int>('number') + 1),
    );
  }

  /// BR-43 for session [sessionId]: its completed sales with no Boleta. A
  /// sale of deposits alone sold nothing, so it is not one of them (BR-103).
  ///
  /// [threshold] is the one stored at a close, for a reprint; without it the
  /// parameter as it is now, for a session still open or closed before v7.
  Future<UndocumentedSales> undocumentedSales(
    String sessionId, {
    int? threshold,
  }) async {
    final rows = await database
        .customSelect(
          'SELECT SUM(l.subtotal) - s.discount AS amount '
          'FROM sales s JOIN sale_lines l ON l.sale_id = s.id '
          'WHERE s.cash_session_id = ? AND s.deleted_at IS NULL '
          "AND s.status = 'completed' AND s.issued_document = 'none' "
          'AND l.deleted_at IS NULL AND l.is_returnable_line = 0 '
          'GROUP BY s.id HAVING amount > 0',
          variables: [Variable<String>(sessionId)],
        )
        .get();
    return UndocumentedSales.of([
      for (final row in rows) row.read<int>('amount'),
    ], threshold: threshold ?? await _parameter(_documentThreshold));
  }

  /// Refuses a [boleta] that cannot be recorded: a field that is not valid, or
  /// a paper already recorded elsewhere. [exceptSaleId] is the sale it is
  /// being corrected on.
  Future<void> requireUsable(
    Boleta boleta, {
    required String context,
    String? exceptSaleId,
  }) async {
    if (BoletaRules.error(boleta) case final message?) {
      throw AppError.validation(
        message: message,
        code: 'boleta',
        context: context,
      );
    }
    final used = await database
        .customSelect(
          'SELECT receipt_number FROM ($_recorded) '
          'WHERE series = ?1 AND number = ?2 '
          'AND (sale_id IS NULL OR sale_id IS NOT ?3) LIMIT 1',
          variables: [
            Variable<String>(boleta.series),
            Variable<String>(boleta.number),
            Variable<String>(exceptSaleId),
          ],
        )
        .getSingleOrNull();
    if (used == null) return;
    final receiptNumber = used.read<int?>('receipt_number');
    throw AppError.business(
      message: AppStrings.replace(
        receiptNumber == null
            ? BoletaStrings.usedByClose
            : BoletaStrings.usedBySale,
        {'boleta': boleta.label, 'number': '$receiptNumber'},
      ),
      code: 'BR-41',
      context: context,
    );
  }

  /// INV-14, against the threshold as it is now: a Boleta for more than S/ 700
  /// carries the customer's DNI (BR-42).
  Future<void> requireIdNumber(
    Boleta boleta, {
    required int total,
    required String context,
  }) async {
    if (boleta.customerIdNumber != null) return;
    final threshold = await _parameter(_idNumberThreshold);
    if (total <= threshold) return;
    throw AppError.validation(
      message: AppStrings.replace(BoletaStrings.idNumberRequired, {
        'amount': Money.format(threshold),
      }),
      code: 'INV-14',
      context: context,
    );
  }

  /// Seeded with the schema; a missing one is a broken database, not a zero.
  Future<int> _parameter(String key) async {
    final row = await (database.select(
      database.parametersTable,
    )..where((p) => p.key.equals(key) & p.deletedAt.isNull())).getSingle();
    return row.value;
  }
}
