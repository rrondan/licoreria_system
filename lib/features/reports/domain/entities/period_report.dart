import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/features/reports/domain/entities/best_seller.dart';
import 'package:licoreria_system/features/reports/domain/entities/non_moving_product.dart';
import 'package:licoreria_system/features/reports/domain/entities/payment_total.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_day.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_figures.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_hour.dart';
import 'package:licoreria_system/features/reports/domain/entities/stock_exit.dart';
import 'package:licoreria_system/features/reports/domain/entities/stock_exit_totals.dart';
import 'package:licoreria_system/features/reports/domain/entities/voided_sale.dart';

part 'period_report.freezed.dart';

/// Everything the reports of a period show, read at one moment.
@freezed
sealed class PeriodReport with _$PeriodReport {
  const factory PeriodReport({
    required ReportFigures figures,

    /// The period's business days up to today, oldest first.
    required List<ReportDay> days,
    required List<BestSeller> bestSellers,

    /// The one list the period does not change.
    required List<NonMovingProduct> nonMoving,

    /// Every method, in the order the app lists them, at 0 when unused.
    required List<PaymentTotal> payments,

    /// Only the hours with a sale, from the store's cutoff on.
    required List<ReportHour> hours,

    /// Newest first, as [stockExits].
    required List<VoidedSale> voidedSales,
    required List<StockExit> stockExits,
    required StockExitTotals exitTotals,
  }) = _PeriodReport;

  const PeriodReport._();

  /// What the sales were paid in all: what was sold and the deposits (BR-22,
  /// BR-103).
  int get paymentsTotal =>
      payments.fold(0, (total, payment) => total + payment.amount);
}
