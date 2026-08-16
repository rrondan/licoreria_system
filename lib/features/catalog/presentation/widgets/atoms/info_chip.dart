import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';

/// A small labelled marker: `Envase`, `Inactivo`, `Sin código`.
///
/// An **atom** by composition rather than by length (ADR-0011 rule 1): it composes
/// no other in-house component. The reference project's 25-line limit is gone
/// because 14 of its 15 atoms broke it, which makes it noise rather than a rule.
///
/// Takes a resolved [Color] instead of a semantic name so that the caller decides
/// meaning and this stays a shape. All colours still come from `AppColors`.
class InfoChip extends StatelessWidget {
  const InfoChip({required this.label, this.color, super.key});

  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final resolved = color ?? AppColors.textSecondary;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxxs,
      ),
      decoration: BoxDecoration(
        color: resolved.withValues(alpha: 0.10),
        borderRadius: AppSpacing.borderRadiusSm,
        border: Border.all(color: resolved.withValues(alpha: 0.35)),
      ),
      child: Text(label, style: AppTextStyles.badge.copyWith(color: resolved)),
    );
  }
}
