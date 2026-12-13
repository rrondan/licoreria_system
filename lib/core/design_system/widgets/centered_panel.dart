import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';

/// The frame of the screens before the shell: a centred card with a title, a
/// line of explanation and the content under it. Sign-in, the recovery and the
/// first-run setup (F10).
class CenteredPanel extends StatelessWidget {
  const CenteredPanel({
    required this.title,
    required this.child,
    this.step,
    this.subtitle,
    this.width = AppSpacing.credentialPanelWidth,
    super.key,
  });

  final String title;

  /// "Paso 2 de 3", above the title.
  final String? step;
  final String? subtitle;
  final double width;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: AppSpacing.pagePadding,
        child: SizedBox(
          width: width,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppSpacing.borderRadiusLg,
              border: Border.all(color: AppColors.border),
            ),
            child: Padding(
              padding: AppSpacing.paddingXl,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (step != null) ...[
                    Text(step!, style: AppTextStyles.caption),
                    AppSpacing.verticalXs,
                  ],
                  Text(title, style: AppTextStyles.pageTitle),
                  if (subtitle != null) ...[
                    AppSpacing.verticalSm,
                    Text(subtitle!, style: AppTextStyles.bodySecondary),
                  ],
                  AppSpacing.verticalXl,
                  child,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
