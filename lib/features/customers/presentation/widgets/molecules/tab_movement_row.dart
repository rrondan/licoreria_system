import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/utils/day_label.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/customers/constants/customers_strings.dart';
import 'package:licoreria_system/features/customers/domain/entities/tab_movement.dart';
import 'package:licoreria_system/features/customers/presentation/forms/customer_labels.dart';

/// One line of a customer's history: what it was, when, who recorded it and
/// how much. A payment takes from the debt and shows with a minus, in green. A
/// voided one stays, struck through, with who voided it and why (BR-83).
class TabMovementRow extends StatelessWidget {
  const TabMovementRow({
    required this.movement,
    this.whyCannotVoid,
    this.onVoid,
    super.key,
  });

  final TabMovement movement;

  /// Shown when they could void it but for the open session (BR-76).
  final String? whyCannotVoid;

  /// `null` hides the button: whoever is looking may not void it (BR-113).
  final VoidCallback? onVoid;

  @override
  Widget build(BuildContext context) {
    final at = DateTime.fromMillisecondsSinceEpoch(movement.occurredAt);
    final when = '${DayLabel.numeric(at)} ${DateFormat.Hm().format(at)}';
    final amount = movement.isPayment ? -movement.amount : movement.amount;
    return Padding(
      padding: AppSpacing.verticalPaddingSm,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  CustomerLabels.movement(movement),
                  style: AppTextStyles.bodyStrong,
                ),
                if (movement.notes case final notes?)
                  Text(notes, style: AppTextStyles.bodySmall),
                Text(
                  [when, movement.userName].join(AppStrings.detailSeparator),
                  style: AppTextStyles.caption,
                ),
                if (movement.isVoided)
                  Text(
                    AppStrings.replace(CustomersStrings.voidedBy, {
                      'name': movement.voidedByName ?? '',
                      'reason': movement.voidReason ?? '',
                    }),
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.danger,
                    ),
                  ),
                if (whyCannotVoid case final reason?)
                  Text(reason, style: AppTextStyles.bodySmall),
              ],
            ),
          ),
          AppSpacing.horizontalSm,
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                Money.format(amount),
                style: movement.isVoided
                    ? AppTextStyles.price.copyWith(
                        color: AppColors.textMuted,
                        decoration: TextDecoration.lineThrough,
                      )
                    : AppTextStyles.price.copyWith(
                        color: movement.isPayment
                            ? AppColors.success
                            : AppColors.textPrimary,
                      ),
              ),
              if (onVoid case final onVoid?)
                TextButton(
                  onPressed: onVoid,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text(CustomersStrings.voidAction),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
