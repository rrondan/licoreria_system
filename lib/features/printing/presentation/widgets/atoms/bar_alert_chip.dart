import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';

/// Corn under n900 content: the dark bar's warning, as the cash session's
/// chip draws it (n900 on corn, 10.2:1). Corn is a fill, never text
/// (ADR-0037).
class BarAlertChip extends StatelessWidget {
  const BarAlertChip({required this.child, super.key});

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
      child: child,
    );
  }
}
