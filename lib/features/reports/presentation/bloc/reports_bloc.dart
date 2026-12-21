import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/reports/domain/entities/period_report.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_period.dart';
import 'package:licoreria_system/features/reports/domain/repositories/reports_repository.dart';
import 'package:licoreria_system/features/reports/domain/usecases/watch_report_usecase.dart';

part 'reports_bloc.freezed.dart';
part 'reports_event.dart';
part 'reports_state.dart';

/// "Reportes": the period and the section shown, and the live reports of that
/// period.
///
/// Today's business day is read on opening, on each change of period and on
/// being shown again, never on its own: nothing moves while she is on the
/// screen. A failed read is not a state (ADR-0022).
@injectable
class ReportsBloc extends Bloc<ReportsEvent, ReportsState> {
  ReportsBloc(this._repository, this._watchReport)
    : super(const ReportsState.loading()) {
    on<ReportsStarted>(_onStarted);
    on<ReportsPeriodKindChosen>(_onPeriodKindChosen);
    on<ReportsPreviousPeriodRequested>(
      (event, emit) => _move(emit, (shown, _) => shown.period.previous),
    );
    on<ReportsNextPeriodRequested>(
      (event, emit) => _move(
        emit,
        (shown, today) =>
            shown.period.holds(today) ? shown.period : shown.period.next,
      ),
    );
    on<ReportsSectionChosen>(_onSectionChosen);
    on<ReportsShownAgain>(
      (event, emit) => _move(
        emit,
        (shown, today) => shown.period.rolledOver(from: shown.today, to: today),
      ),
    );
    on<ReportsReportReceived>(_onReportReceived);
  }

  final ReportsRepository _repository;
  final WatchReportUseCase _watchReport;

  StreamSubscription<PeriodReport>? _report;

  Future<void> _onStarted(
    ReportsStarted event,
    Emitter<ReportsState> emit,
  ) async {
    final today = await _today();
    if (today == null) return;
    emit(
      ReportsState.ready(
        period: ReportPeriod.of(ReportPeriodKind.day, today),
        today: today,
        section: ReportSection.summary,
        report: null,
      ),
    );
    await _watchShown();
  }

  /// The new kind of the period holding today, when today is in the one
  /// shown; otherwise the one holding the first day shown.
  Future<void> _onPeriodKindChosen(
    ReportsPeriodKindChosen event,
    Emitter<ReportsState> emit,
  ) => _move(
    emit,
    (shown, today) => shown.period.kind == event.kind
        ? shown.period
        : ReportPeriod.of(
            event.kind,
            shown.period.holds(shown.today) ? today : shown.period.firstDay,
          ),
  );

  void _onSectionChosen(
    ReportsSectionChosen event,
    Emitter<ReportsState> emit,
  ) {
    final current = state;
    if (current is! ReportsReady) return;
    emit(current.copyWith(section: event.section));
  }

  void _onReportReceived(
    ReportsReportReceived event,
    Emitter<ReportsState> emit,
  ) {
    final current = state;
    if (current is! ReportsReady ||
        current.period != event.period ||
        current.today != event.today) {
      return;
    }
    emit(current.copyWith(report: event.report));
  }

  /// Shows the period [choose] picks, seen on today's business day.
  Future<void> _move(
    Emitter<ReportsState> emit,
    ReportPeriod Function(ReportsReady shown, DateTime today) choose,
  ) async {
    final today = await _today();
    final current = state;
    if (today == null || current is! ReportsReady) return;
    final period = choose(current, today);
    if (period == current.period && today == current.today) return;
    emit(
      current.copyWith(
        period: period,
        today: today,
        // Never one period's figures under another's name.
        report: period == current.period ? current.report : null,
      ),
    );
    await _watchShown();
  }

  Future<DateTime?> _today() async {
    switch (await _repository.businessToday()) {
      case Success(:final data):
        return data;
      case Error(:final error):
        addError(error);
        return null;
    }
  }

  /// Reads the period the state shows, in place of the one read before.
  Future<void> _watchShown() async {
    final shown = state;
    if (shown is! ReportsReady) return;
    final result = await _watchReport(
      WatchReportParams(period: shown.period, today: shown.today),
    );
    final current = state;
    // Another period was asked for meanwhile: that call reads it.
    if (current is! ReportsReady ||
        current.period != shown.period ||
        current.today != shown.today) {
      return;
    }
    switch (result) {
      case Success(:final data):
        unawaited(_report?.cancel());
        _report = data.listen(
          (report) => add(
            ReportsEvent.reportReceived(shown.period, shown.today, report),
          ),
        );
      case Error(:final error):
        addError(error);
    }
  }

  @override
  Future<void> close() async {
    await _report?.cancel();
    return super.close();
  }
}
