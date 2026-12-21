part of 'reports_bloc.dart';

@freezed
sealed class ReportsEvent with _$ReportsEvent {
  /// The screen opened.
  const factory ReportsEvent.started() = ReportsStarted;

  /// "Día", "Semana" or "Mes".
  const factory ReportsEvent.periodKindChosen(ReportPeriodKind kind) =
      ReportsPeriodKindChosen;

  /// "Anterior".
  const factory ReportsEvent.previousPeriodRequested() =
      ReportsPreviousPeriodRequested;

  /// "Siguiente".
  const factory ReportsEvent.nextPeriodRequested() = ReportsNextPeriodRequested;

  const factory ReportsEvent.sectionChosen(ReportSection section) =
      ReportsSectionChosen;

  /// She came back to its tab.
  const factory ReportsEvent.shownAgain() = ReportsShownAgain;

  /// What the reports of [period], seen on [today], are now.
  const factory ReportsEvent.reportReceived(
    ReportPeriod period,
    DateTime today,
    PeriodReport report,
  ) = ReportsReportReceived;
}
