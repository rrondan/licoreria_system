import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';

/// One row of a report table: the first cell takes the room left, the others
/// are fixed and right-aligned, so header and rows line up.
class ReportRow extends StatelessWidget {
  const ReportRow({required this.cells, super.key});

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
            for (final (index, cell) in cells.indexed)
              if (index == 0)
                Expanded(
                  child: Padding(
                    padding: AppSpacing.cellPadding,
                    child: Align(alignment: Alignment.centerLeft, child: cell),
                  ),
                )
              else
                SizedBox(
                  width: AppSpacing.reportColumnWidth,
                  child: Padding(
                    padding: AppSpacing.cellPadding,
                    child: Align(alignment: Alignment.centerRight, child: cell),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
