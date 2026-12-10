import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';

/// The frame of the screens before anyone is signed in: a centred card with a
/// title, a line of explanation and the content under it.
class CredentialPanel extends StatelessWidget {
  const CredentialPanel({
    required this.title,
    required this.child,
    this.subtitle,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: AppSpacing.pagePadding,
        child: SizedBox(
          width: AppSpacing.credentialPanelWidth,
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
