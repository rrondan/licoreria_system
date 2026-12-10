import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/utils/money.dart';

/// A label and an amount on one line, the amount aligned right.
class CashTotalRow extends StatelessWidget {
  const CashTotalRow({
    required this.label,
    required this.amount,
    this.isStrong = false,
    super.key,
  });

  final String label;

  /// Céntimos, signed.
  final int amount;

  /// The line the others add up to.
  final bool isStrong;

  @override
  Widget build(BuildContext context) {
    final style = isStrong ? AppTextStyles.bodyStrong : AppTextStyles.body;
    return Padding(
      padding: AppSpacing.verticalPaddingSm,
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(
            Money.format(amount),
            style: isStrong ? AppTextStyles.price : style,
          ),
        ],
      ),
    );
  }
}
