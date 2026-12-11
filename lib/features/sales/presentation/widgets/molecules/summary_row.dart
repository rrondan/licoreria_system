import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/utils/money.dart';

/// A label and an amount in the sale summary: the products, a deposit. A
/// deposit is green, as every returnable is (ADR-0037).
class SummaryRow extends StatelessWidget {
  const SummaryRow({
    required this.label,
    required this.amount,
    this.isDeposit = false,
    super.key,
  });

  final String label;
  final int amount;
  final bool isDeposit;

  @override
  Widget build(BuildContext context) {
    final color = isDeposit ? AppColors.returnable : AppColors.textSecondary;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTextStyles.body.copyWith(color: color),
            ),
          ),
          AppSpacing.horizontalMd,
          Text(
            Money.format(amount),
            style: AppTextStyles.price.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}
