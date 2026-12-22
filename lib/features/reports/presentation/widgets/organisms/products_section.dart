import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/utils/day_label.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/reports/constants/reports_strings.dart';
import 'package:licoreria_system/features/reports/domain/entities/best_seller.dart';
import 'package:licoreria_system/features/reports/domain/entities/non_moving_product.dart';
import 'package:licoreria_system/features/reports/domain/entities/period_report.dart';
import 'package:licoreria_system/features/reports/presentation/widgets/atoms.dart';
import 'package:licoreria_system/features/reports/presentation/widgets/molecules.dart';
import 'package:licoreria_system/features/reports/presentation/widgets/organisms/report_table.dart';

/// "Productos": what sold the most in the period, and what has not sold in the
/// last 30 days. Slivers.
class ProductsSection extends StatelessWidget {
  const ProductsSection({required this.report, super.key});

  final PeriodReport report;

  @override
  Widget build(BuildContext context) {
    return SliverMainAxisGroup(
      slivers: [
        ReportTable(
          title: ReportsStrings.bestSellersTitle,
          columns: const [
            ReportColumn.text(ReportsStrings.columnProduct),
            ReportColumn.figure(ReportsStrings.columnUnits),
            ReportColumn.figure(ReportsStrings.columnSold),
            ReportColumn.figure(ReportsStrings.columnProfit),
          ],
          rowCount: report.bestSellers.length,
          cellsOf: (row) => _sellerCells(report.bestSellers[row]),
          emptyText: ReportsStrings.noSales,
        ),
        ReportTable(
          title: ReportsStrings.nonMovingTitle,
          columns: const [
            ReportColumn.text(ReportsStrings.columnProduct),
            ReportColumn.figure(ReportsStrings.columnStock),
            ReportColumn.figure(ReportsStrings.columnLastSale),
          ],
          rowCount: report.nonMoving.length,
          cellsOf: (row) => _idleCells(report.nonMoving[row]),
          emptyText: ReportsStrings.noNonMoving,
        ),
      ],
    );
  }

  static Widget _name(String name) =>
      LineText(name, style: AppTextStyles.bodyStrong);

  static List<Widget> _sellerCells(BestSeller seller) => [
    _name(seller.name),
    Text(Money.formatQuantity(seller.units), style: AppTextStyles.quantity),
    Text(Money.format(seller.sold), style: AppTextStyles.price),
    Text(switch (seller.grossProfit) {
      null => ReportsStrings.noFigure,
      final profit => Money.format(profit),
    }, style: AppTextStyles.price),
  ];

  static List<Widget> _idleCells(NonMovingProduct product) => [
    _name(product.name),
    StockFigure(stock: product.stock),
    Text(switch (product.lastSaleDay) {
      null => ReportsStrings.neverSold,
      final day => DayLabel.weekdayShort(day),
    }, style: AppTextStyles.body),
  ];
}
