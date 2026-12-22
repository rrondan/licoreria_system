import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/auth/permission.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/reports/domain/entities/period_report.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_period.dart';
import 'package:licoreria_system/features/reports/domain/repositories/reports_repository.dart';

part 'export_report_usecase.freezed.dart';

@freezed
sealed class ExportReportParams with _$ExportReportParams {
  const factory ExportReportParams({
    required ReportPeriod period,

    /// The business day [report] was seen on.
    required DateTime today,
    required PeriodReport report,
  }) = _ExportReportParams;
}

/// Saves the figures on the screen as CSV files, for the administrator alone
/// (BR-110, BR-113). Answers the full path of their folder.
@injectable
class ExportReportUseCase implements UseCase<String, ExportReportParams> {
  const ExportReportUseCase(this._repository, this._currentUser);

  final ReportsRepository _repository;
  final CurrentUser _currentUser;

  @override
  Future<Result<String, AppError>> call(ExportReportParams params) async {
    final denied = _currentUser.deny(
      Permission.viewReports,
      context: 'exportReport',
    );
    if (denied != null) return Error(denied);
    return _repository.exportReport(
      period: params.period,
      today: params.today,
      report: params.report,
    );
  }
}
