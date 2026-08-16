import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';

/// A notice that stays on screen until the situation changes.
///
/// **Not a toast.** ADR-0020 rule 7 is explicit that `AppError.hardware` and
/// `AppError.business` are actionable by the operator and need a persistent channel;
/// the reference project's notice service auto-dismissed after a few seconds, which
/// is useless for "out of paper". The same reasoning applies to a failed catalog
/// lookup: she needs to be able to read it while she does something about it.
class CatalogNotice extends StatelessWidget {
  const CatalogNotice({
    required this.message,
    this.isError = false,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String message;
  final bool isError;

  /// An optional trailing action — BR-93's "unknown barcode offers to create
  /// the product" is what this exists for. `null` unless [onAction] is also
  /// given.
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final color = isError ? AppColors.danger : AppColors.info;
    final surface = isError ? AppColors.dangerSurface : AppColors.infoSurface;

    return Container(
      width: double.infinity,
      padding: AppSpacing.paddingMd,
      decoration: BoxDecoration(
        color: surface,
        borderRadius: AppSpacing.borderRadiusMd,
        border: Border.all(color: color),
      ),
      child: Row(
        children: [
          Icon(
            isError ? Icons.error_outline : Icons.info_outline,
            color: color,
            size: AppSpacing.xl,
          ),
          AppSpacing.horizontalMd,
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.body.copyWith(color: AppColors.textPrimary),
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ),
    );
  }
}
