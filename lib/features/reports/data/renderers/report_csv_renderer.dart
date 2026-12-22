import 'package:intl/intl.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/constants/payment_strings.dart';
import 'package:licoreria_system/core/constants/stock_exit_strings.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/reports/constants/reports_strings.dart';
import 'package:licoreria_system/features/reports/domain/entities/period_report.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_period.dart';

/// A file of the export: its name, and its text with the byte-order mark.
typedef ReportFile = ({String name, String content});

/// The tables of a period as CSV files, one each, in the order of the screen.
///
/// Separated by semicolons: with Windows in Spanish (Peru) a spreadsheet opens
/// a file with commas in one column. The byte-order mark is what makes it read
/// the accents.
abstract final class ReportCsvRenderer {
  static const String _byteOrderMark = '\uFEFF';
  static const String _separator = ';';
  static const String _lineEnd = '\r\n';

  static final DateFormat _day = DateFormat('yyyy-MM-dd');
  static final DateFormat _dayAndTime = DateFormat('yyyy-MM-dd HH:mm');

  /// What would end a field early if it were not quoted.
  static final RegExp _breaksRow = RegExp('[;"\r\n]');

  /// What a spreadsheet takes for the start of a formula.
  static final RegExp _startsFormula = RegExp('^[=+@-]');

  /// The files of [report], as seen on the business day [today].
  static List<ReportFile> render({
    required ReportPeriod period,
    required DateTime today,
    required PeriodReport report,
  }) {
    String named(String table) => AppStrings.replace(ReportsStrings.fileName, {
      'table': table,
      'first': _day.format(period.firstDay),
      'last': _day.format(period.lastDay),
    });
    return [
      (name: named(ReportsStrings.fileSummary), content: _summary(report)),
      (name: named(ReportsStrings.fileByDay), content: _byDay(report)),
      (name: named(ReportsStrings.fileProducts), content: _products(report)),
      (
        name: AppStrings.replace(ReportsStrings.fileNonMoving, {
          'today': _day.format(today),
        }),
        content: _nonMoving(report),
      ),
      (name: named(ReportsStrings.filePayments), content: _payments(report)),
      (name: named(ReportsStrings.fileHours), content: _hours(report)),
      (name: named(ReportsStrings.fileVoided), content: _voided(report)),
      (name: named(ReportsStrings.fileExits), content: _exits(report)),
      (
        name: named(ReportsStrings.fileExitTotals),
        content: _exitTotals(report),
      ),
    ];
  }

  static String _summary(PeriodReport report) {
    final figures = report.figures;
    return _table(
      const [
        ReportsStrings.sold,
        ReportsStrings.salesCount,
        ReportsStrings.grossProfit,
        ReportsStrings.margin,
        ReportsStrings.chilledRevenue,
        ReportsStrings.deposits,
        ReportsStrings.columnSoldWithoutCost,
      ],
      [
        [
          _amount(figures.sold),
          '${figures.salesCount}',
          _amount(figures.grossProfit),
          '${figures.marginPercent ?? ''}',
          _amount(figures.chilledRevenue),
          _amount(figures.depositsCollected),
          _amount(figures.soldWithoutCost),
        ],
      ],
    );
  }

  static String _byDay(PeriodReport report) => _table(
    const [
      ReportsStrings.columnDay,
      ReportsStrings.columnSales,
      ReportsStrings.columnSold,
      ReportsStrings.columnProfit,
    ],
    [
      for (final day in report.days)
        [
          _day.format(day.day),
          '${day.salesCount}',
          _amount(day.sold),
          _amount(day.grossProfit),
        ],
    ],
  );

  static String _products(PeriodReport report) => _table(
    const [
      ReportsStrings.columnProduct,
      ReportsStrings.columnUnits,
      ReportsStrings.columnSold,
      ReportsStrings.columnProfit,
    ],
    [
      for (final seller in report.bestSellers)
        [
          _text(seller.name),
          '${seller.units}',
          _amount(seller.sold),
          _amount(seller.grossProfit),
        ],
    ],
  );

  static String _nonMoving(PeriodReport report) => _table(
    const [
      ReportsStrings.columnProduct,
      ReportsStrings.columnStock,
      ReportsStrings.columnLastSale,
    ],
    [
      for (final product in report.nonMoving)
        [
          _text(product.name),
          '${product.stock}',
          switch (product.lastSaleDay) {
            null => ReportsStrings.neverSold,
            final day => _day.format(day),
          },
        ],
    ],
  );

  static String _payments(PeriodReport report) => _table(
    const [ReportsStrings.columnMethod, ReportsStrings.columnAmount],
    [
      for (final payment in report.payments)
        [PaymentStrings.of(payment.method), _amount(payment.amount)],
      [ReportsStrings.paymentsTotal, _amount(report.paymentsTotal)],
    ],
  );

  static String _hours(PeriodReport report) => _table(
    const [
      ReportsStrings.columnHour,
      ReportsStrings.columnSales,
      ReportsStrings.columnSold,
    ],
    [
      for (final hour in report.hours)
        [
          ReportsStrings.hourLabel(hour.hour),
          '${hour.salesCount}',
          _amount(hour.sold),
        ],
    ],
  );

  static String _voided(PeriodReport report) => _table(
    const [
      ReportsStrings.columnNumber,
      ReportsStrings.columnDate,
      ReportsStrings.columnTotal,
      ReportsStrings.columnReason,
      ReportsStrings.columnVoidedBy,
    ],
    [
      for (final sale in report.voidedSales)
        [
          '${sale.receiptNumber}',
          _dayAndTime.format(sale.occurredAt),
          _amount(sale.total),
          _text(sale.reason),
          _text(sale.voidedByName),
        ],
    ],
  );

  static String _exits(PeriodReport report) => _table(
    const [
      ReportsStrings.columnDate,
      ReportsStrings.columnType,
      ReportsStrings.columnProduct,
      ReportsStrings.columnUnits,
      ReportsStrings.columnCost,
      ReportsStrings.columnReason,
    ],
    [
      for (final exit in report.stockExits)
        [
          _dayAndTime.format(exit.occurredAt),
          StockExitStrings.of(exit.type),
          _text(exit.productName),
          '${exit.units}',
          _amount(exit.cost),
          _text(exit.reason),
        ],
    ],
  );

  static String _exitTotals(PeriodReport report) {
    final totals = report.exitTotals;
    return _table(
      const [
        ReportsStrings.shrinkageCost,
        ReportsStrings.ownUseCost,
        ReportsStrings.externalWithdrawalCost,
        ReportsStrings.cashReceived,
      ],
      [
        [
          _amount(totals.shrinkageCost),
          _amount(totals.ownUseCost),
          _amount(totals.externalWithdrawalCost),
          _amount(totals.cashReceived),
        ],
      ],
    );
  }

  /// `1234.50`. What the screen shows as "—" or "Sin costo" is left empty.
  static String _amount(int? centimos) =>
      centimos == null ? '' : Money.formatForInput(centimos);

  /// What someone typed: marked as text if it would run as a formula. A
  /// negative figure does not go through here.
  static String _text(String typed) =>
      _startsFormula.hasMatch(typed) ? "'$typed" : typed;

  static String _table(List<String> columns, List<List<String>> rows) {
    final text = StringBuffer(_byteOrderMark);
    for (final row in [columns, ...rows]) {
      text
        ..write(row.map(_field).join(_separator))
        ..write(_lineEnd);
    }
    return text.toString();
  }

  static String _field(String value) =>
      _breaksRow.hasMatch(value) ? '"${value.replaceAll('"', '""')}"' : value;
}
