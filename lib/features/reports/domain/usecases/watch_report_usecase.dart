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

part 'watch_report_usecase.freezed.dart';

@freezed
sealed class WatchReportParams with _$WatchReportParams {
  const factory WatchReportParams({
    required ReportPeriod period,

    /// Today's business day.
    required DateTime today,
  }) = _WatchReportParams;
}

/// The live reports of a period, for the administrator alone (BR-110,
/// BR-113). A refusal is the `Error`; the stream carries no `Result`
/// (ADR-0022).
@injectable
class WatchReportUseCase
    implements UseCase<Stream<PeriodReport>, WatchReportParams> {
  const WatchReportUseCase(this._repository, this._currentUser);

  final ReportsRepository _repository;
  final CurrentUser _currentUser;

  @override
  Future<Result<Stream<PeriodReport>, AppError>> call(
    WatchReportParams params,
  ) async {
    final denied = _currentUser.deny(
      Permission.viewReports,
      context: 'watchReport',
    );
    if (denied != null) return Error(denied);
    return Success(_repository.watchReport(params.period, params.today));
  }
}
