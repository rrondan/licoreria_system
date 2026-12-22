import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/features/reports/presentation/widgets/molecules/report_column.dart';

/// One row of a report table, its cells laid out as [columns] say, so header
/// and rows line up.
class ReportRow extends StatelessWidget {
  const ReportRow({required this.columns, required this.cells, super.key});

  final List<ReportColumn> columns;
  final List<Widget> cells;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.divider)),
      ),
      child: SizedBox(
        height: AppSpacing.tableRowHeight,
        child: Row(
          children: [
            for (final (index, column) in columns.indexed)
              if (column.width case final width?)
                SizedBox(width: width, child: _cell(column, cells[index]))
              else
                Expanded(child: _cell(column, cells[index])),
          ],
        ),
      ),
    );
  }

  static Widget _cell(ReportColumn column, Widget cell) => Padding(
    padding: AppSpacing.cellPadding,
    child: Align(alignment: column.alignment, child: cell),
  );
}
