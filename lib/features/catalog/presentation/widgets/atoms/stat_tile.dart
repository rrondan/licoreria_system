import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';

/// One figure, large, with what it is above it: "Stock · 72 unidades".
///
/// The catalog's detail pane shows two side by side (ADR-0038), so the number
/// she came to check is the biggest thing in the pane. On cal, not white, so
/// the tile reads as a panel inside the white pane rather than a field to type
/// into.
class StatTile extends StatelessWidget {
  const StatTile({
    required this.label,
    required this.value,
    this.unit,
    super.key,
  });

  final String label;
  final String value;

  /// Shown after [value], smaller: "unidades".
  final String? unit;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: AppSpacing.borderRadiusLg,
      ),
      child: Padding(
        padding: AppSpacing.paddingMd,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppTextStyles.caption),
            AppSpacing.verticalXxxs,
            Text.rich(
              TextSpan(
                text: value,
                style: AppTextStyles.statFigure,
                children: [
                  if (unit != null)
                    TextSpan(
                      text: ' $unit',
                      style: AppTextStyles.bodySecondary,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
