import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/reports/domain/entities/period_report.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_period.dart';
import 'package:licoreria_system/features/reports/domain/usecases/watch_report_usecase.dart';
import 'package:licoreria_system/features/reports/presentation/bloc/reports_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/reports_fixtures.dart';
import '../../../../support/reports_mocks.dart';
import '../../../../support/user_fixtures.dart';

void main() {
  /// The business day the repository answers; at 00:30 of the 10th, the 9th.
  late DateTime today;
  late MockReportsRepository repository;
  late StreamController<PeriodReport> reports;

  ReportPeriod period(ReportPeriodKind kind, int day, [int month = 12]) =>
      ReportPeriod.of(kind, DateTime(2026, month, day));

  setUpAll(() {
    registerFallbackValue(period(ReportPeriodKind.day, 1));
    registerFallbackValue(DateTime(2026));
  });

  setUp(() {
    today = DateTime(2026, 12, 9);
    repository = MockReportsRepository();
    reports = StreamController<PeriodReport>.broadcast();
    when(() => repository.businessToday())
        .thenAnswer((_) async => Success(today));
    // Each period's report says which one it is: the sales count is its
    // first day.
    when(() => repository.watchReport(any(), any())).thenAnswer((call) {
      final asked = call.positionalArguments.first as ReportPeriod;
      return Stream.value(buildReport(salesCount: asked.firstDay.day));
    });
  });

  tearDown(() => reports.close());

  ReportsBloc build() =>
      ReportsBloc(repository, WatchReportUseCase(repository, signedInAdmin()));

  Future<void> send(ReportsBloc bloc, ReportsEvent event) async {
    bloc.add(event);
    await pumpEventQueue();
  }

  /// A bloc opened and read, then sent [events] one after another.
  Future<ReportsReady> after(List<ReportsEvent> events) async {
    final bloc = build();
    addTearDown(bloc.close);
    await send(bloc, const ReportsEvent.started());
    for (final event in events) {
      await send(bloc, event);
    }
    return bloc.state as ReportsReady;
  }

  blocTest<ReportsBloc, ReportsState>(
    'BR-10: should open on the day of today\'s business day, on Resumen',
    build: build,
    act: (bloc) => bloc.add(const ReportsEvent.started()),
    expect: () => [
      ReportsState.ready(
        period: period(ReportPeriodKind.day, 9),
        today: DateTime(2026, 12, 9),
        section: ReportSection.summary,
        report: null,
      ),
      ReportsState.ready(
        period: period(ReportPeriodKind.day, 9),
        today: DateTime(2026, 12, 9),
        section: ReportSection.summary,
        report: buildReport(salesCount: 9),
      ),
    ],
  );

  test('should move to the previous and the next period, and show its '
      'report', () async {
    var state = await after(const [ReportsEvent.previousPeriodRequested()]);
    expect(state.period, period(ReportPeriodKind.day, 8));
    expect(state.report, buildReport(salesCount: 8));

    state = await after(const [
      ReportsEvent.previousPeriodRequested(),
      ReportsEvent.previousPeriodRequested(),
      ReportsEvent.nextPeriodRequested(),
    ]);
    expect(state.period, period(ReportPeriodKind.day, 8));
  });

  test('should not go past the period that holds today', () async {
    final state = await after(const [ReportsEvent.nextPeriodRequested()]);

    expect(state.period, period(ReportPeriodKind.day, 9));
    expect(state.report, buildReport(salesCount: 9));
  });

  test('should show the current week or month from the current day, and the '
      'one of the day shown from a past one', () async {
    var state = await after(const [
      ReportsEvent.periodKindChosen(ReportPeriodKind.week),
    ]);
    expect(state.period, period(ReportPeriodKind.week, 9));

    state = await after(const [
      ReportsEvent.periodKindChosen(ReportPeriodKind.month),
      ReportsEvent.previousPeriodRequested(),
      ReportsEvent.periodKindChosen(ReportPeriodKind.day),
    ]);
    expect(state.period, period(ReportPeriodKind.day, 1, 11));
  });

  test('should keep the section across periods', () async {
    final state = await after(const [
      ReportsEvent.sectionChosen(ReportSection.products),
      ReportsEvent.periodKindChosen(ReportPeriodKind.week),
      ReportsEvent.previousPeriodRequested(),
    ]);

    expect(state.section, ReportSection.products);
    expect(state.period, period(ReportPeriodKind.week, 2));
  });

  test('should move a current period to the current one when shown again on '
      'another business day', () async {
    final bloc = build();
    addTearDown(bloc.close);
    await send(bloc, const ReportsEvent.started());
    today = DateTime(2026, 12, 10);
    await pumpEventQueue();
    // Nothing moves while she is on it.
    expect(
      (bloc.state as ReportsReady).period,
      period(ReportPeriodKind.day, 9),
    );

    await send(bloc, const ReportsEvent.shownAgain());

    final state = bloc.state as ReportsReady;
    expect(state.period, period(ReportPeriodKind.day, 10));
    expect(state.today, DateTime(2026, 12, 10));
    expect(state.report, buildReport(salesCount: 10));
  });

  test('should leave a past period where it was when shown again', () async {
    final bloc = build();
    addTearDown(bloc.close);
    await send(bloc, const ReportsEvent.started());
    await send(bloc, const ReportsEvent.previousPeriodRequested());
    today = DateTime(2026, 12, 10);

    await send(bloc, const ReportsEvent.shownAgain());

    final state = bloc.state as ReportsReady;
    expect(state.period, period(ReportPeriodKind.day, 8));
    expect(state.today, DateTime(2026, 12, 10));
  });

  test('should show each new value of the period\'s report, and none of the '
      'one left behind', () async {
    final first = StreamController<PeriodReport>();
    addTearDown(first.close);
    when(() => repository.watchReport(period(ReportPeriodKind.day, 9), any()))
        .thenAnswer((_) => first.stream);
    final bloc = build();
    addTearDown(bloc.close);
    await send(bloc, const ReportsEvent.started());
    first.add(buildReport(sold: 100));
    await pumpEventQueue();
    expect((bloc.state as ReportsReady).report, buildReport(sold: 100));
    first.add(buildReport(sold: 200));
    await pumpEventQueue();
    expect((bloc.state as ReportsReady).report, buildReport(sold: 200));

    await send(bloc, const ReportsEvent.previousPeriodRequested());

    expect(first.hasListener, isFalse);
    expect((bloc.state as ReportsReady).report, buildReport(salesCount: 8));
  });
}
