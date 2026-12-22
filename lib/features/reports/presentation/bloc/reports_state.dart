part of 'reports_bloc.dart';

/// The sections of the screen.
enum ReportSection { summary, products, paymentsAndHours, voidsAndExits }

@freezed
sealed class ReportsState with _$ReportsState {
  /// Until today's business day is known.
  const factory ReportsState.loading() = ReportsLoading;

  const factory ReportsState.ready({
    required ReportPeriod period,

    /// The business day last read.
    required DateTime today,
    required ReportSection section,

    /// `null` while the reports of [period] are being read.
    required PeriodReport? report,

    /// The CSV files are being written.
    @Default(false) bool isExporting,

    /// The folder of the files just exported, for the notice.
    String? exportedTo,

    /// Why the export failed: it takes the place of the notice.
    String? exportError,

    /// Why the folder did not open: it goes under the notice.
    String? folderError,
  }) = ReportsReady;
}
