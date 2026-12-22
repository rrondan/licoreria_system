import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/design_system/widgets/filter_pill.dart';
import 'package:licoreria_system/core/design_system/widgets/on_hidden.dart';
import 'package:licoreria_system/core/di/injection.dart';
import 'package:licoreria_system/features/reports/constants/reports_strings.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_period.dart';
import 'package:licoreria_system/features/reports/presentation/bloc/reports_bloc.dart';
import 'package:licoreria_system/features/reports/presentation/widgets/widgets.dart';

/// "Reportes" — BR-101, for the administrator. Reached from the user menu; the
/// router shows "Necesita al administrador" instead for an assistant.
class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<ReportsBloc>()..add(const ReportsEvent.started()),
      child: const ReportsPageBody(),
    );
  }
}

/// The screen without its `BlocProvider`, for widget tests.
class ReportsPageBody extends StatelessWidget {
  const ReportsPageBody({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<ReportsBloc>();
    return Scaffold(
      appBar: AppBar(title: const Text(ReportsStrings.title)),
      body: OnHidden(
        onHidden: () => bloc.add(const ReportsEvent.messageDismissed()),
        onShown: () => bloc.add(const ReportsEvent.shownAgain()),
        child: BlocBuilder<ReportsBloc, ReportsState>(
          builder: (context, state) => switch (state) {
            ReportsLoading() => const Center(
              child: CircularProgressIndicator(),
            ),
            final ReportsReady ready => _Ready(state: ready),
          },
        ),
      ),
    );
  }
}

/// The period, the export and the sections on top, the section chosen scrolling under
/// them.
class _Ready extends StatelessWidget {
  const _Ready({required this.state});

  final ReportsReady state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<ReportsBloc>();
    final report = state.report;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.lg,
            AppSpacing.xl,
            AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: PeriodBar(
                      period: state.period,
                      today: state.today,
                      onKindChosen: (kind) =>
                          bloc.add(ReportsEvent.periodKindChosen(kind)),
                      onPrevious: () => bloc.add(
                        const ReportsEvent.previousPeriodRequested(),
                      ),
                      onNext: () =>
                          bloc.add(const ReportsEvent.nextPeriodRequested()),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: report == null || state.isExporting
                        ? null
                        : () => bloc.add(const ReportsEvent.exportRequested()),
                    icon: const Icon(Icons.file_download_outlined),
                    label: const Text(ReportsStrings.export),
                  ),
                ],
              ),
              AppSpacing.verticalMd,
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  for (final section in ReportSection.values)
                    FilterPill(
                      label: switch (section) {
                        ReportSection.summary => ReportsStrings.summarySection,
                        ReportSection.products =>
                          ReportsStrings.productsSection,
                        ReportSection.paymentsAndHours =>
                          ReportsStrings.paymentsSection,
                        ReportSection.voidsAndExits =>
                          ReportsStrings.exitsSection,
                      },
                      isSelected: section == state.section,
                      onPressed: () =>
                          bloc.add(ReportsEvent.sectionChosen(section)),
                    ),
                ],
              ),
              if (state.exportError case final error?) ...[
                AppSpacing.verticalMd,
                Text(error, style: AppTextStyles.error),
              ] else if (state.exportedTo case final folder?) ...[
                AppSpacing.verticalMd,
                ExportNotice(
                  folder: folder,
                  folderError: state.folderError,
                  onOpenFolder: () =>
                      bloc.add(const ReportsEvent.folderRequested()),
                ),
              ],
            ],
          ),
        ),
        const Divider(),
        Expanded(
          child: report == null
              ? const Center(child: CircularProgressIndicator())
              : CustomScrollView(
                  // Another period or section starts at the top.
                  key: ValueKey((state.period, state.section)),
                  slivers: [
                    SliverPadding(
                      padding: AppSpacing.pagePadding,
                      sliver: switch (state.section) {
                        ReportSection.summary => SummarySection(
                          report: report,
                          listsDays: state.period.kind != ReportPeriodKind.day,
                        ),
                        ReportSection.products => ProductsSection(
                          report: report,
                        ),
                        ReportSection.paymentsAndHours => PaymentsSection(
                          report: report,
                        ),
                        ReportSection.voidsAndExits => ExitsSection(
                          report: report,
                        ),
                      },
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}
