import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/reports/domain/entities/period_report.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_period.dart';
import 'package:licoreria_system/features/reports/domain/usecases/export_report_usecase.dart';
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
    registerFallbackValue(buildReport());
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

  ReportsBloc build() => ReportsBloc(
    repository,
    WatchReportUseCase(repository, signedInAdmin()),
    ExportReportUseCase(repository, signedInAdmin()),
  );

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

  group('the export', () {
    const folder = r'C:\reports';
    const exportRequested = ReportsEvent.exportRequested();
    const notSaved = AppError.persistence(
      message: 'No se pudo guardar',
      code: null,
      context: null,
    );
    const notOpened = AppError.unknown(
      message: 'No se pudo abrir la carpeta.',
      code: null,
      context: null,
    );

    /// Each export asked for, answered by the test.
    late List<Completer<Result<String, AppError>>> exports;
    late ReportsBloc bloc;

    setUp(() async {
      exports = [];
      when(
        () => repository.exportReport(
          period: any(named: 'period'),
          today: any(named: 'today'),
          report: any(named: 'report'),
        ),
      ).thenAnswer((_) {
        exports.add(Completer());
        return exports.last.future;
      });
      bloc = build();
      addTearDown(bloc.close);
      await send(bloc, const ReportsEvent.started());
    });

    ReportsReady ready() => bloc.state as ReportsReady;

    /// The folder said, why the export failed and why the folder did not open.
    (String?, String?, String?) message() =>
        (ready().exportedTo, ready().exportError, ready().folderError);

    Future<void> answer(Result<String, AppError> result) async {
      exports.last.complete(result);
      await pumpEventQueue();
    }

    Future<void> exported() async {
      await send(bloc, exportRequested);
      await answer(const Success(folder));
      expect(message(), (folder, null, null));
    }

    test('should save the figures shown when it was pressed, whatever she '
        'opens meanwhile, and once', () async {
      await send(bloc, exportRequested);
      expect(ready().isExporting, isTrue);

      await send(bloc, const ReportsEvent.previousPeriodRequested());
      await send(bloc, exportRequested);

      expect(exports, hasLength(1));
      verify(
        () => repository.exportReport(
          period: period(ReportPeriodKind.day, 9),
          today: DateTime(2026, 12, 9),
          report: buildReport(salesCount: 9),
        ),
      ).called(1);

      await answer(const Success(folder));

      expect(ready().isExporting, isFalse);
      expect(message(), (folder, null, null));
      expect(ready().period, period(ReportPeriodKind.day, 8));
      expect(ready().report, buildReport(salesCount: 8));
    });

    test('should do nothing until the figures are there', () async {
      when(() => repository.watchReport(any(), any()))
          .thenAnswer((_) => reports.stream);
      await send(bloc, const ReportsEvent.previousPeriodRequested());

      await send(bloc, exportRequested);

      expect(ready().report, isNull);
      expect(ready().isExporting, isFalse);
      expect(exports, isEmpty);
    });

    test('should say why it failed, and still when the period changed '
        'meanwhile', () async {
      await send(bloc, exportRequested);
      await send(
        bloc,
        const ReportsEvent.periodKindChosen(ReportPeriodKind.week),
      );

      await answer(const Error(notSaved));

      expect(message(), (null, 'No se pudo guardar', null));
      expect(ready().isExporting, isFalse);
      expect(ready().period, period(ReportPeriodKind.week, 9));
    });

    test('should keep the message of an export that ends while the change of '
        'period reads the business day', () async {
      await send(bloc, exportRequested);
      final reading = Completer<Result<DateTime, AppError>>();
      when(repository.businessToday).thenAnswer((_) => reading.future);
      await send(bloc, const ReportsEvent.previousPeriodRequested());

      await answer(const Success(folder));
      reading.complete(Success(today));
      await pumpEventQueue();

      expect(ready().period, period(ReportPeriodKind.day, 8));
      expect(message(), (folder, null, null));
    });

    const previous = ReportsEvent.previousPeriodRequested();
    const dismissed = ReportsEvent.messageDismissed();
    for (final (what, event, again) in [
      ('the previous period', previous, previous),
      (
        'another kind of period',
        const ReportsEvent.periodKindChosen(ReportPeriodKind.month),
        const ReportsEvent.periodKindChosen(ReportPeriodKind.week),
      ),
      ('leaving the tab', dismissed, dismissed),
      ('another export', exportRequested, exportRequested),
    ]) {
      test('$what should take the notice and the error away', () async {
        await exported();
        await send(bloc, event);
        expect(message(), (null, null, null));

        if (exports.last.isCompleted) await send(bloc, exportRequested);
        await answer(const Error(notSaved));
        expect(message(), (null, 'No se pudo guardar', null));
        await send(bloc, again);
        expect(message(), (null, null, null));
      });
    }

    test('should take the notice away on the next period too', () async {
      await send(bloc, const ReportsEvent.previousPeriodRequested());
      await exported();

      await send(bloc, const ReportsEvent.nextPeriodRequested());

      expect(message(), (null, null, null));
    });

    test('should keep the notice when she presses the kind of period '
        'already shown', () async {
      await exported();

      await send(
        bloc,
        const ReportsEvent.periodKindChosen(ReportPeriodKind.day),
      );

      expect(message(), (folder, null, null));
    });

    test('should keep the notice on another section, on new figures and on '
        'moving to today by itself', () async {
      when(() => repository.watchReport(any(), any()))
          .thenAnswer((_) => reports.stream);
      today = DateTime(2026, 12, 10);
      await exported();

      await send(
        bloc,
        const ReportsEvent.sectionChosen(ReportSection.voidsAndExits),
      );
      await send(bloc, const ReportsEvent.shownAgain());
      reports.add(buildReport(sold: 100));
      await pumpEventQueue();

      expect(ready().period, period(ReportPeriodKind.day, 10));
      expect(ready().report, buildReport(sold: 100));
      expect(message(), (folder, null, null));
    });

    test('a folder that does not open should keep the notice, with the error '
        'until she tries again', () async {
      when(repository.openFolder)
          .thenAnswer((_) async => const Error(notOpened));
      await exported();

      await send(bloc, const ReportsEvent.folderRequested());
      expect(message(), (folder, null, 'No se pudo abrir la carpeta.'));

      when(repository.openFolder).thenAnswer((_) async => const Success(null));
      await send(bloc, const ReportsEvent.folderRequested());
      expect(message(), (folder, null, null));
    });

    test('a folder that does not open should say nothing once the notice is '
        'gone', () async {
      final opening = Completer<Result<void, AppError>>();
      when(repository.openFolder).thenAnswer((_) => opening.future);
      await exported();
      await send(bloc, const ReportsEvent.folderRequested());
      await send(bloc, const ReportsEvent.messageDismissed());

      opening.complete(const Error(notOpened));
      await pumpEventQueue();

      expect(message(), (null, null, null));
    });

    test('should end in silence when the screen closed meanwhile', () async {
      await send(bloc, exportRequested);
      clearInteractions(repository);
      final closing = bloc.close();
      await pumpEventQueue();

      await answer(const Success(folder));
      await closing;

      expect(ready().exportedTo, isNull);
      verifyNever(repository.businessToday);
      verifyNever(() => repository.watchReport(any(), any()));
    });
  });
}
