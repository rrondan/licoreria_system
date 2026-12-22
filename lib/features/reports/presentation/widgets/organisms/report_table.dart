import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/features/reports/presentation/widgets/molecules.dart';

/// A titled table of a report, as slivers of the section that scrolls. With no
/// rows it says [emptyText] instead, under [summary] if there is one.
class ReportTable extends StatelessWidget {
  const ReportTable({
    required this.title,
    required this.columns,
    required this.rowCount,
    required this.cellsOf,
    this.emptyText = '',
    this.summary,
    super.key,
  });

  final String title;
  final List<ReportColumn> columns;
  final int rowCount;
  final List<Widget> Function(int row) cellsOf;
  final String emptyText;

  /// Between the title and the table.
  final Widget? summary;

  @override
  Widget build(BuildContext context) {
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(
              top: AppSpacing.xl,
              bottom: AppSpacing.sm,
            ),
            child: Text(title, style: AppTextStyles.sectionTitle),
          ),
        ),
        if (summary case final summary?)
          SliverPadding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            sliver: SliverToBoxAdapter(child: summary),
          ),
        if (rowCount == 0)
          SliverToBoxAdapter(
            child: Text(emptyText, style: AppTextStyles.bodySecondary),
          )
        else ...[
          SliverToBoxAdapter(
            child: ReportRow(
              columns: columns,
              cells: [
                for (final column in columns)
                  Text(column.label, style: AppTextStyles.columnHeader),
              ],
            ),
          ),
          SliverFixedExtentList.builder(
            itemExtent: AppSpacing.tableRowHeight,
            itemCount: rowCount,
            itemBuilder: (_, row) =>
                ReportRow(columns: columns, cells: cellsOf(row)),
          ),
        ],
      ],
    );
  }
}
