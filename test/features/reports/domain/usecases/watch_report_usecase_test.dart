import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/auth/current_user.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/reports/domain/entities/period_report.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_period.dart';
import 'package:licoreria_system/features/reports/domain/usecases/watch_report_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/reports_fixtures.dart';
import '../../../../support/reports_mocks.dart';
import '../../../../support/user_fixtures.dart';

/// Reports are the administrator's (BR-110, BR-113).
void main() {
  final today = DateTime(2026, 12, 10);
  final period = ReportPeriod.of(ReportPeriodKind.day, today);
  final params = WatchReportParams(period: period, today: today);
  late MockReportsRepository repository;

  setUp(() {
    repository = MockReportsRepository();
    when(() => repository.watchReport(period, today))
        .thenAnswer((_) => Stream.value(buildReport(sold: 100)));
  });

  for (final (who, user) in [
    ('the assistant', signedInAssistant()),
    ('nobody signed in', CurrentUser()),
  ]) {
    test('BR-113: should refuse $who, and read nothing', () async {
      final result = await WatchReportUseCase(repository, user)(params);

      expect(
        result,
        isA<Error<Stream<PeriodReport>, AppError>>().having(
          (e) => e.error.code,
          'code',
          'BR-113',
        ),
      );
      verifyNever(() => repository.watchReport(period, today));
    });
  }

  test('BR-110: should give the administrator the live report', () async {
    final result = await WatchReportUseCase(repository, signedInAdmin())(
      params,
    );

    final stream = (result as Success<Stream<PeriodReport>, AppError>).data;
    expect(await stream.first, buildReport(sold: 100));
  });
}
