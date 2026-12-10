import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';

/// What an assistant sees on a screen reserved for the administrator — BR-113:
/// "a screen reached anyway shows that it needs the administrator rather than
/// the data". The buttons that lead here are hidden; this is for a stale route.
class NeedsAdministratorScreen extends StatelessWidget {
  const NeedsAdministratorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: Padding(
          padding: AppSpacing.pagePadding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline),
              AppSpacing.verticalMd,
              const Text(
                AppStrings.needsAdministratorTitle,
                style: AppTextStyles.sectionTitle,
              ),
              AppSpacing.verticalSm,
              const Text(
                AppStrings.needsAdministrator,
                style: AppTextStyles.bodySecondary,
                textAlign: TextAlign.center,
              ),
              AppSpacing.verticalLg,
              FilledButton(
                onPressed: () => context.go('/'),
                child: const Text(AppStrings.backToStart),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
