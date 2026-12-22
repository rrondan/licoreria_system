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

  /// "Exportar CSV".
  const factory ReportsEvent.exportRequested() = ReportsExportRequested;

  /// "Abrir carpeta".
  const factory ReportsEvent.folderRequested() = ReportsFolderRequested;

  /// She left for another tab: what the export said goes away.
  const factory ReportsEvent.messageDismissed() = ReportsMessageDismissed;

  /// What the reports of [period], seen on [today], are now.
  const factory ReportsEvent.reportReceived(
    ReportPeriod period,
    DateTime today,
    PeriodReport report,
  ) = ReportsReportReceived;
}
