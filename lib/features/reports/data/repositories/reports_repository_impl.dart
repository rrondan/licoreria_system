import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/datasources/folder_opener_data_source.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/repositories/base_repository.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/reports/data/datasources/report_files_data_source.dart';
import 'package:licoreria_system/features/reports/data/datasources/reports_local_data_source.dart';
import 'package:licoreria_system/features/reports/data/renderers/report_csv_renderer.dart';
import 'package:licoreria_system/features/reports/domain/entities/period_report.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_period.dart';
import 'package:licoreria_system/features/reports/domain/repositories/reports_repository.dart';

@LazySingleton(as: ReportsRepository)
class ReportsRepositoryImpl extends BaseRepository
    implements ReportsRepository {
  const ReportsRepositoryImpl(this._dataSource, this._files, this._folders);

  final ReportsLocalDataSource _dataSource;
  final ReportFilesDataSource _files;
  final FolderOpenerDataSource _folders;

  /// A `PeriodReport` compares its lists element by element, so `distinct` is
  /// enough here (ADR-0033).
  @override
  Stream<PeriodReport> watchReport(ReportPeriod period, DateTime today) =>
      _dataSource.watchReport(period, today).distinct();

  @override
  Future<Result<DateTime, AppError>> businessToday() =>
      guard(_dataSource.businessToday);

  @override
  Future<Result<String, AppError>> exportReport({
    required ReportPeriod period,
    required DateTime today,
    required PeriodReport report,
  }) => guard(() async {
    await _files.write(
      ReportCsvRenderer.render(period: period, today: today, report: report),
    );
    return _files.directory.path;
  });

  @override
  Future<Result<void, AppError>> openFolder() =>
      guard(() => _folders.open(_files.directory));
}
