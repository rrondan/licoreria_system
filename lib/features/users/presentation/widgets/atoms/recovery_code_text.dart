import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';

/// The recovery code, large and spaced, on its own panel — BR-116. Selectable,
/// in case she prefers to copy it somewhere as well as onto paper.
class RecoveryCodeText extends StatelessWidget {
  const RecoveryCodeText({required this.code, super.key});

  final String code;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppSpacing.borderRadiusLg,
        border: Border.all(color: AppColors.borderStrong),
      ),
      child: Padding(
        padding: AppSpacing.paddingLg,
        child: Center(
          child: SelectableText(code, style: AppTextStyles.recoveryCode),
        ),
      ),
    );
  }
}
