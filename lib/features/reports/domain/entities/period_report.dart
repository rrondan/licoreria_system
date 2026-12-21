import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/features/reports/domain/entities/best_seller.dart';
import 'package:licoreria_system/features/reports/domain/entities/non_moving_product.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_day.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_figures.dart';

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
  }) = _PeriodReport;
}
