import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/features/reports/presentation/widgets/molecules.dart';

/// A titled table of a report, as slivers of the section that scrolls. With no
/// rows it says [emptyText] instead.
class ReportTable extends StatelessWidget {
  const ReportTable({
    required this.title,
    required this.columns,
    required this.rowCount,
    required this.cellsOf,
    this.emptyText = '',
    super.key,
  });

  final String title;
  final List<String> columns;
  final int rowCount;
  final List<Widget> Function(int row) cellsOf;
  final String emptyText;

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
        if (rowCount == 0)
          SliverToBoxAdapter(
            child: Text(emptyText, style: AppTextStyles.bodySecondary),
          )
        else ...[
          SliverToBoxAdapter(
            child: ReportRow(
              cells: [
                for (final column in columns)
                  Text(column, style: AppTextStyles.columnHeader),
              ],
            ),
          ),
          SliverFixedExtentList.builder(
            itemExtent: AppSpacing.tableRowHeight,
            itemCount: rowCount,
            itemBuilder: (_, row) => ReportRow(cells: cellsOf(row)),
          ),
        ],
      ],
    );
  }
}
