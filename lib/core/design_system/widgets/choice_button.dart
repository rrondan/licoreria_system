import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';

/// One option of a short, exclusive choice laid out as buttons: the category
/// in quick add and bulk load (ADR-0038).
///
/// Five or six categories fit on one line at 1366 px, so every option is in
/// view and one click picks it — a dropdown costs two clicks and hides the
/// options she is choosing between. Chosen, it takes the focus blue, "where
/// you are" (ADR-0037); the filter chips use ink instead, because a filter
/// is a view of the data rather than a value being entered.
class ChoiceButton extends StatelessWidget {
  const ChoiceButton({
    required this.label,
    required this.isSelected,
    required this.onPressed,
    super.key,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: isSelected,
      button: true,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: isSelected ? AppColors.selectedSurface : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: AppSpacing.borderRadiusMd,
          side: isSelected
              ? const BorderSide(color: AppColors.focus, width: AppSpacing.xxxs)
              : const BorderSide(color: AppColors.borderStrong),
        ),
        child: InkWell(
          onTap: onPressed,
          borderRadius: AppSpacing.borderRadiusMd,
          hoverColor: AppColors.hoverOverlay,
          child: Padding(
            padding: AppSpacing.listRowPadding,
            child: Text(
              label,
              style: AppTextStyles.label.copyWith(
                color: isSelected ? AppColors.focus : AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
