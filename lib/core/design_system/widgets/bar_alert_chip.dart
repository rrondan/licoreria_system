import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';

/// Corn under n900 text, 11/700: the dark bar's warning (n900 on corn,
/// 10.2:1). Corn is a fill, never text (ADR-0037).
///
/// Shared by the cash session and the print queue (PR #12 review, 12).
class BarAlertChip extends StatelessWidget {
  const BarAlertChip({required this.child, super.key});

  /// The text style of any [Text] in [child] that gives none.
  static TextStyle get textStyle =>
      AppTextStyles.badge.copyWith(color: AppColors.n900);

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: AppSpacing.chipHeight,
      padding: AppSpacing.horizontalPaddingSm,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.corn,
        borderRadius: AppSpacing.borderRadiusSm,
      ),
      child: DefaultTextStyle(style: textStyle, child: child),
    );
  }
}
