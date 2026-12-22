import 'package:flutter/material.dart';
import 'package:licoreria_system/core/constants/payment_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/reports/constants/reports_strings.dart';
import 'package:licoreria_system/features/reports/domain/entities/period_report.dart';
import 'package:licoreria_system/features/reports/domain/entities/report_hour.dart';
import 'package:licoreria_system/features/reports/presentation/widgets/molecules.dart';
import 'package:licoreria_system/features/reports/presentation/widgets/organisms/report_table.dart';

/// "Pagos y horas": what the sales were paid with, and at what time they were
/// made. Slivers.
class PaymentsSection extends StatelessWidget {
  const PaymentsSection({required this.report, super.key});

  final PeriodReport report;

  @override
  Widget build(BuildContext context) {
    return SliverMainAxisGroup(
      slivers: [
        ReportTable(
          title: ReportsStrings.byMethodTitle,
          columns: const [
            ReportColumn.text(ReportsStrings.columnMethod),
            ReportColumn.figure(ReportsStrings.columnAmount),
          ],
          // The total is the last row.
          rowCount: report.payments.length + 1,
          cellsOf: _paymentCells,
        ),
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.only(top: AppSpacing.sm),
            child: Text(
              ReportsStrings.paymentsNote,
              style: AppTextStyles.bodySecondary,
            ),
          ),
        ),
        ReportTable(
          title: ReportsStrings.byHourTitle,
          columns: const [
            ReportColumn.text(ReportsStrings.columnHour),
            ReportColumn.figure(ReportsStrings.columnSales),
            ReportColumn.figure(ReportsStrings.columnSold),
          ],
          rowCount: report.hours.length,
          cellsOf: (row) => _hourCells(report.hours[row]),
          emptyText: ReportsStrings.noSales,
        ),
      ],
    );
  }

  List<Widget> _paymentCells(int row) {
    if (row == report.payments.length) {
      return [
        const Text(
          ReportsStrings.paymentsTotal,
          style: AppTextStyles.bodyStrong,
        ),
        Text(
          Money.format(report.paymentsTotal),
          style: AppTextStyles.priceLarge,
        ),
      ];
    }
    final payment = report.payments[row];
    return [
      Text(PaymentStrings.of(payment.method), style: AppTextStyles.body),
      Text(Money.format(payment.amount), style: AppTextStyles.price),
    ];
  }

  static List<Widget> _hourCells(ReportHour hour) => [
    Text(ReportsStrings.hourLabel(hour.hour), style: AppTextStyles.body),
    Text(Money.formatQuantity(hour.salesCount), style: AppTextStyles.quantity),
    Text(Money.format(hour.sold), style: AppTextStyles.price),
  ];
}
