import 'package:flutter/material.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/utils/day_label.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/reports/constants/reports_strings.dart';
import 'package:licoreria_system/features/reports/domain/entities/period_report.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_day.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_figures.dart';
import 'package:licoreria_system/features/reports/presentation/widgets/atoms.dart';
import 'package:licoreria_system/features/reports/presentation/widgets/organisms/report_table.dart';

/// "Resumen": the six figures and, for a week or a month, each day. Slivers.
class SummarySection extends StatelessWidget {
  const SummarySection({
    required this.report,
    required this.listsDays,
    super.key,
  });

  final PeriodReport report;
  final bool listsDays;

  @override
  Widget build(BuildContext context) {
    final figures = report.figures;
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(child: _figures(figures)),
        if (figures.soldWithoutCost > 0)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Text(
                AppStrings.replace(ReportsStrings.soldWithoutCost, {
                  'amount': Money.format(figures.soldWithoutCost),
                }),
                style: AppTextStyles.bodySecondary,
              ),
            ),
          ),
        if (listsDays)
          ReportTable(
            title: ReportsStrings.byDayTitle,
            columns: const [
              ReportsStrings.columnDay,
              ReportsStrings.columnSales,
              ReportsStrings.columnSold,
              ReportsStrings.columnProfit,
            ],
            rowCount: report.days.length,
            cellsOf: (row) => _dayCells(report.days[row]),
          ),
      ],
    );
  }

  static Widget _figures(ReportFigures figures) {
    final margin = figures.marginPercent;
    final tiles = [
      (ReportsStrings.sold, Money.format(figures.sold)),
      (ReportsStrings.salesCount, Money.formatQuantity(figures.salesCount)),
      (ReportsStrings.grossProfit, _profit(figures.grossProfit)),
      (
        ReportsStrings.margin,
        margin == null
            ? ReportsStrings.noFigure
            : AppStrings.replace(ReportsStrings.percent, {
                'percent': '$margin',
              }),
      ),
      (ReportsStrings.chilledRevenue, Money.format(figures.chilledRevenue)),
      (ReportsStrings.deposits, Money.format(figures.depositsCollected)),
    ];
    return Row(
      children: [
        for (final (index, (label, value)) in tiles.indexed) ...[
          if (index > 0) AppSpacing.horizontalMd,
          Expanded(
            child: FigureTile(label: label, value: value),
          ),
        ],
      ],
    );
  }

  static List<Widget> _dayCells(ReportDay day) => [
    Text(DayLabel.weekdayShort(day.day), style: AppTextStyles.body),
    Text(Money.formatQuantity(day.salesCount), style: AppTextStyles.quantity),
    Text(Money.format(day.sold), style: AppTextStyles.price),
    Text(_profit(day.grossProfit), style: AppTextStyles.price),
  ];

  static String _profit(int? profit) =>
      profit == null ? ReportsStrings.noFigure : Money.format(profit);
}
