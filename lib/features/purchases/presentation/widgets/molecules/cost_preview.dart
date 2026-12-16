import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/features/purchases/domain/entities/price_under_cost.dart';
import 'package:licoreria_system/features/purchases/presentation/forms/purchase_labels.dart';

/// Under a line: the product's cost per unit now and after this purchase
/// (BR-61), and each price left under it (BR-66). The warning never blocks.
class CostPreview extends StatelessWidget {
  const CostPreview({
    required this.costBefore,
    required this.costAfter,
    required this.warnings,
    super.key,
  });

  final int costBefore;

  /// Null while none of the product's lines is valid.
  final int? costAfter;
  final List<PriceUnderCost> warnings;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.xxxs,
      children: [
        Text(
          PurchaseLabels.cost(before: costBefore, after: costAfter),
          style: AppTextStyles.bodySecondary,
        ),
        for (final warning in warnings)
          Row(
            spacing: AppSpacing.xs,
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: AppColors.warning,
                size: AppSpacing.lg,
              ),
              Expanded(
                child: Text(
                  PurchaseLabels.underCost(warning),
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.warning,
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
