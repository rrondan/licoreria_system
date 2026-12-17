import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';

/// The foot of the purchase: its total, to compare with the supplier's
/// document (F5 step 3), and its two actions.
class PurchaseTotalBar extends StatelessWidget {
  const PurchaseTotalBar({
    required this.total,
    required this.totalError,
    required this.onDiscard,
    required this.onRecord,
    super.key,
  });

  final int total;
  final String? totalError;
  final VoidCallback onDiscard;

  /// Null while it cannot be recorded: no line yet, or recording.
  final VoidCallback? onRecord;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: AppSpacing.lg,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                spacing: AppSpacing.md,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  const Text(
                    PurchasesStrings.total,
                    style: AppTextStyles.sectionTitle,
                  ),
                  Text(Money.format(total), style: AppTextStyles.saleTotal),
                ],
              ),
              const Text(
                PurchasesStrings.compareWithDocument,
                style: AppTextStyles.bodySecondary,
              ),
              if (totalError case final error?)
                Text(error, style: AppTextStyles.error),
            ],
          ),
        ),
        OutlinedButton(
          onPressed: onDiscard,
          child: const Text(PurchasesStrings.discard),
        ),
        FilledButton(
          onPressed: onRecord,
          child: const Text(PurchasesStrings.record),
        ),
      ],
    );
  }
}
