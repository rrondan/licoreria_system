import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';

/// One figure of a period under its name.
class FigureTile extends StatelessWidget {
  const FigureTile({required this.label, required this.value, super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.borderRadiusLg,
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: AppSpacing.paddingLg,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppTextStyles.label),
            AppSpacing.verticalXxs,
            // A figure is never cut: it shrinks to the tile.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value, style: AppTextStyles.statFigure),
            ),
          ],
        ),
      ),
    );
  }
}
