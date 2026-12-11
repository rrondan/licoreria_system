import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';

/// A key as printed on the keyboard: `F12`, `Enter`, `Supr` — the `keycap`
/// role of the 2026-12-10 redesign: badge text, n900 on surfaceMuted, an n400
/// edge (3.2:1). [onPrimary] draws it inside a teja button: white text, a teja
/// tint edge, no fill.
class KeyCap extends StatelessWidget {
  const KeyCap(this.label, {this.onPrimary = false, super.key});

  final String label;
  final bool onPrimary;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: AppSpacing.keyCapHeight,
      padding: AppSpacing.horizontalPaddingXs,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: onPrimary ? null : AppColors.surfaceMuted,
        borderRadius: AppSpacing.borderRadiusSm,
        border: Border.all(
          color: onPrimary ? AppColors.primaryLight : AppColors.borderStrong,
        ),
      ),
      child: Text(
        label,
        style: AppTextStyles.badge.copyWith(
          color: onPrimary ? AppColors.textOnPrimary : AppColors.textPrimary,
        ),
      ),
    );
  }
}
