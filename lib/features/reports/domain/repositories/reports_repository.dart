import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/reports/domain/entities/period_report.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_period.dart';

/// The reads of the reports (BR-101) and their export. They record nothing.
abstract interface class ReportsRepository {
  /// The reports of [period], seen on the business day [today]. Live and
  /// deduplicated (ADR-0022, ADR-0033).
  Stream<PeriodReport> watchReport(ReportPeriod period, DateTime today);

  /// Today's business day, with the store's cutoff (BR-10).
  Future<Result<DateTime, AppError>> businessToday();

  /// Saves [report] as CSV files, one for each table, over the ones of the same
  /// [period]. Answers the full path of their folder.
  Future<Result<String, AppError>> exportReport({
    required ReportPeriod period,
    required DateTime today,
    required PeriodReport report,
  });

  /// Shows the folder of the exported files in Explorer.
  Future<Result<void, AppError>> openFolder();
}
