import 'package:flutter/material.dart';
import 'package:licoreria_system/core/constants/stock_exit_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/utils/day_label.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/reports/constants/reports_strings.dart';
import 'package:licoreria_system/features/reports/domain/entities/period_report.dart';
import 'package:licoreria_system/features/reports/domain/entities/stock_exit.dart';
import 'package:licoreria_system/features/reports/domain/entities/stock_exit_totals.dart';
import 'package:licoreria_system/features/reports/domain/entities/voided_sale.dart';
import 'package:licoreria_system/features/reports/presentation/widgets/atoms.dart';
import 'package:licoreria_system/features/reports/presentation/widgets/molecules.dart';
import 'package:licoreria_system/features/reports/presentation/widgets/organisms/report_table.dart';

/// "Anuladas y salidas": the sales taken back and what left without one
/// (BR-102, BR-104). Slivers.
class ExitsSection extends StatelessWidget {
  const ExitsSection({required this.report, super.key});

  final PeriodReport report;

  @override
  Widget build(BuildContext context) {
    return SliverMainAxisGroup(
      slivers: [
        ReportTable(
          title: ReportsStrings.voidedTitle,
          columns: const [
            ReportColumn.text(
              ReportsStrings.columnNumber,
              width: AppSpacing.compactColumnWidth,
            ),
            _dateColumn,
            ReportColumn.figure(
              ReportsStrings.columnTotal,
              width: AppSpacing.numericColumnWidth,
            ),
            ReportColumn.text(ReportsStrings.columnReason),
            ReportColumn.text(
              ReportsStrings.columnVoidedBy,
              width: AppSpacing.reportNameWidth,
            ),
          ],
          rowCount: report.voidedSales.length,
          cellsOf: (row) => _voidedCells(report.voidedSales[row]),
          emptyText: ReportsStrings.noVoided,
        ),
        ReportTable(
          title: ReportsStrings.exitsTitle,
          summary: _totals(report.exitTotals),
          columns: const [
            _dateColumn,
            ReportColumn.text(
              ReportsStrings.columnType,
              width: AppSpacing.statusColumnWidth,
            ),
            ReportColumn.text(ReportsStrings.columnProduct),
            ReportColumn.figure(
              ReportsStrings.columnUnits,
              width: AppSpacing.numericColumnWidth,
            ),
            ReportColumn.figure(ReportsStrings.columnCost),
            ReportColumn.text(ReportsStrings.columnReason),
          ],
          rowCount: report.stockExits.length,
          cellsOf: (row) => _exitCells(report.stockExits[row]),
          emptyText: ReportsStrings.noExits,
        ),
      ],
    );
  }

  static const ReportColumn _dateColumn = ReportColumn.text(
    ReportsStrings.columnDate,
    width: AppSpacing.reportColumnWidth,
  );

  static Widget _totals(StockExitTotals totals) => FigureRow(
    figures: [
      (ReportsStrings.shrinkageCost, Money.format(totals.shrinkageCost)),
      (ReportsStrings.ownUseCost, Money.format(totals.ownUseCost)),
      (
        ReportsStrings.externalWithdrawalCost,
        Money.format(totals.externalWithdrawalCost),
      ),
      (ReportsStrings.cashReceived, Money.format(totals.cashReceived)),
    ],
  );

  static List<Widget> _voidedCells(VoidedSale sale) => [
    Text('${sale.receiptNumber}', style: AppTextStyles.quantity),
    LineText(DayLabel.weekdayShortWithTime(sale.occurredAt)),
    Text(Money.format(sale.total), style: AppTextStyles.price),
    ReasonText(sale.reason),
    LineText(sale.voidedByName),
  ];

  static List<Widget> _exitCells(StockExit exit) => [
    LineText(DayLabel.weekdayShortWithTime(exit.occurredAt)),
    LineText(StockExitStrings.of(exit.type)),
    LineText(exit.productName, style: AppTextStyles.bodyStrong),
    Text(Money.formatQuantity(exit.units), style: AppTextStyles.quantity),
    switch (exit.cost) {
      null => const Text(ReportsStrings.noCost, style: AppTextStyles.body),
      final cost => Text(Money.format(cost), style: AppTextStyles.price),
    },
    ReasonText(exit.reason),
  ];
}
