import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/reports/domain/entities/period_report.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_period.dart';

/// The reads of the reports (BR-101). They record nothing.
abstract interface class ReportsRepository {
  /// The reports of [period], seen on the business day [today]. Live and
  /// deduplicated (ADR-0022, ADR-0033).
  Stream<PeriodReport> watchReport(ReportPeriod period, DateTime today);

  /// Today's business day, with the store's cutoff (BR-10).
  Future<Result<DateTime, AppError>> businessToday();
}
