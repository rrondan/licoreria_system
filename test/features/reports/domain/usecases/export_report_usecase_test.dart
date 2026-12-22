import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_period.dart';
import 'package:licoreria_system/features/reports/domain/usecases/export_report_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/reports_fixtures.dart';
import '../../../../support/reports_mocks.dart';
import '../../../../support/user_fixtures.dart';

/// Exporting is the administrator's, as seeing the reports is (BR-110, BR-113).
void main() {
  final today = DateTime(2026, 12, 10);
  final params = ExportReportParams(
    period: ReportPeriod.of(ReportPeriodKind.day, today),
    today: today,
    report: buildReport(sold: 100),
  );
  late MockReportsRepository repository;

  setUp(() {
    repository = MockReportsRepository();
    when(
      () => repository.exportReport(
        period: params.period,
        today: today,
        report: params.report,
      ),
    ).thenAnswer((_) async => const Success(r'C:\reports'));
  });

  for (final (who, user) in [
    ('the assistant', signedInAssistant()),
    ('nobody signed in', CurrentUser()),
  ]) {
    test('BR-113: should refuse $who, and write nothing', () async {
      final result = await ExportReportUseCase(repository, user)(params);

      expect(
        result,
        isA<Error<String, AppError>>().having(
          (e) => e.error.code,
          'code',
          'BR-113',
        ),
      );
      verifyZeroInteractions(repository);
    });
  }

  test('BR-110: should give the administrator the folder', () async {
    final result = await ExportReportUseCase(repository, signedInAdmin())(
      params,
    );

    expect((result as Success<String, AppError>).data, r'C:\reports');
  });
}
