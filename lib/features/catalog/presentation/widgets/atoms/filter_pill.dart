import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';

/// One chip of the filter row above a table: "Todas · 12", "Cerveza · 4".
///
/// Lit, it is ink with cal text — the design's "this one". Unlit, it is a white
/// control with the strong border every control edge uses (ADR-0037 review
/// decision 1). [isWarning] tints an unlit chip the colour of what it filters
/// for, so "Por reponer" reads as a warning before she reads the word.
///
/// The corners stay on the token scale; the design's fully round pills wait
/// for Phase 2 with the rest of its radii (ADR-0037 review decision 3).
class FilterPill extends StatelessWidget {
  const FilterPill({
    required this.label,
    required this.isSelected,
    required this.onPressed,
    this.isWarning = false,
    super.key,
  });

  final String label;
  final bool isSelected;
  final bool isWarning;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final (fill, foreground) = switch ((isSelected, isWarning)) {
      (true, _) => (AppColors.filterSelected, AppColors.onFilterSelected),
      (false, true) => (AppColors.warningSurface, AppColors.warning),
      (false, false) => (AppColors.surface, AppColors.textPrimary),
    };

    return Semantics(
      selected: isSelected,
      button: true,
      child: Material(
        color: fill,
        shape: RoundedRectangleBorder(
          borderRadius: AppSpacing.borderRadiusMd,
          side: BorderSide(
            color: isSelected
                ? AppColors.filterSelected
                : AppColors.borderStrong,
          ),
        ),
        child: InkWell(
          onTap: onPressed,
          borderRadius: AppSpacing.borderRadiusMd,
          hoverColor: AppColors.hoverOverlay,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            child: Text(
              label,
              style: AppTextStyles.label.copyWith(color: foreground),
            ),
          ),
        ),
      ),
    );
  }
}
