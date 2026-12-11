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
    this.action,
    super.key,
  });

  final String label;

  /// Céntimos, signed.
  final int amount;

  /// The line the others add up to.
  final bool isStrong;

  /// A link beside the label, such as "Ver ventas".
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final style = isStrong ? AppTextStyles.bodyStrong : AppTextStyles.body;
    return Padding(
      padding: AppSpacing.verticalPaddingSm,
      child: Row(
        children: [
          // The label wraps before it pushes the amount out of a narrow
          // dialog; the link stays beside it.
          Expanded(
            child: Row(
              children: [
                Flexible(child: Text(label, style: style)),
                if (action case final action?) ...[
                  AppSpacing.horizontalSm,
                  action,
                ],
              ],
            ),
          ),
          Text(
            Money.format(amount),
            style: isStrong ? AppTextStyles.price : style,
          ),
        ],
      ),
    );
  }
}
