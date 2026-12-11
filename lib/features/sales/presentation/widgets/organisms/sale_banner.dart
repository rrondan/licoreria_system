import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/features/sales/presentation/widgets/atoms.dart';

/// A notice across the top of the screen, or under the field: what happened
/// in bold, then what to do, and one action (2026-12-10 redesign).
///
/// Warning when she can go on (no session yet: the cart can still be built);
/// danger when something must be done first (yesterday's session, an unknown
/// code, a failure). The action is San Blas and outlined: it goes somewhere,
/// it does not confirm anything, so it is never teja.
class SaleBanner extends StatelessWidget {
  const SaleBanner({
    required this.lead,
    required this.rest,
    required this.actionLabel,
    required this.onAction,
    this.isError = false,
    this.actionKey,
    this.compact = false,
    super.key,
  });

  /// The bold part: what happened.
  final String lead;

  /// What to do about it.
  final String rest;
  final String actionLabel;
  final VoidCallback onAction;
  final bool isError;

  /// A key drawn inside the action ("Enter"), when one presses it.
  final String? actionKey;

  /// Under the field rather than across the top: no icon, a smaller action.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final color = isError ? AppColors.danger : AppColors.warning;
    final message = Text.rich(
      TextSpan(
        style: AppTextStyles.body.copyWith(color: color),
        children: [
          TextSpan(
            text: lead,
            style: AppTextStyles.body.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
          TextSpan(text: rest),
        ],
      ),
    );
    return Container(
      constraints: compact
          ? null
          : const BoxConstraints(minHeight: AppSpacing.formRowHeight),
      padding: compact
          ? const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            )
          : const EdgeInsets.only(left: AppSpacing.lg, right: AppSpacing.md),
      decoration: BoxDecoration(
        color: isError ? AppColors.dangerSurface : AppColors.warningSurface,
        borderRadius: AppSpacing.borderRadiusMd,
        border: Border.all(color: color),
      ),
      child: Row(
        children: [
          if (!compact) ...[
            Icon(
              Icons.warning_amber,
              color: color,
              size: AppSpacing.xl - AppSpacing.xxs,
            ),
            AppSpacing.horizontalMd,
          ],
          Expanded(child: message),
          AppSpacing.horizontalMd,
          ExcludeFocus(
            child: OutlinedButton(
              onPressed: onAction,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.link,
                backgroundColor: AppColors.surface,
                side: const BorderSide(color: AppColors.link),
                minimumSize: Size(
                  0,
                  compact ? AppSpacing.xxl : AppSpacing.xxl + AppSpacing.xxs,
                ),
                textStyle: compact
                    ? AppTextStyles.bodyStrong
                    : AppTextStyles.button,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(actionLabel),
                  if (actionKey case final key?) ...[
                    AppSpacing.horizontalSm,
                    KeyCap(key),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
