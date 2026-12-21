import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/repositories/base_repository.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/reports/data/datasources/reports_local_data_source.dart';
import 'package:licoreria_system/features/reports/domain/entities/period_report.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_period.dart';
import 'package:licoreria_system/features/reports/domain/repositories/reports_repository.dart';

@LazySingleton(as: ReportsRepository)
class ReportsRepositoryImpl extends BaseRepository
    implements ReportsRepository {
  const ReportsRepositoryImpl(this._dataSource);

  final ReportsLocalDataSource _dataSource;

  /// A `PeriodReport` compares its lists element by element, so `distinct` is
  /// enough here (ADR-0033).
  @override
  Stream<PeriodReport> watchReport(ReportPeriod period, DateTime today) =>
      _dataSource.watchReport(period, today).distinct();

  @override
  Future<Result<DateTime, AppError>> businessToday() =>
      guard(_dataSource.businessToday);
}
