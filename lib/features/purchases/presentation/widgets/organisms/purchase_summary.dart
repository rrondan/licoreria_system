import 'package:flutter/material.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';
import 'package:licoreria_system/features/purchases/domain/entities/recorded_purchase.dart';
import 'package:licoreria_system/features/purchases/presentation/forms/purchase_labels.dart';

/// What a recorded purchase changed, read from what was written: each
/// product's units and cost per unit, the empties handed to the supplier
/// (BR-32), and every price left under its new cost (F5, BR-66).
class PurchaseSummary extends StatelessWidget {
  const PurchaseSummary({
    required this.purchase,
    required this.onNewPurchase,
    super.key,
  });

  final RecordedPurchase purchase;
  final VoidCallback onNewPurchase;

  @override
  Widget build(BuildContext context) {
    final underCost = [
      for (final product in purchase.products)
        if (product.underCost.isNotEmpty) product,
    ];
    return SingleChildScrollView(
      padding: AppSpacing.pagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.md,
        children: [
          Text(
            PurchaseLabels.recorded(purchase),
            style: AppTextStyles.pageTitle,
          ),
          // BR-127: the name the transaction read, not the picker's.
          if (purchase.supplierName case final name?)
            Text(
              AppStrings.replace(PurchasesStrings.recordedSupplier, {
                'name': name,
              }),
              style: AppTextStyles.bodySecondary,
            ),
          for (final product in purchase.products)
            Text(
              PurchaseLabels.recordedProduct(product),
              style: AppTextStyles.body,
            ),
          // BR-32: the empties handed, after what the lines changed.
          if (purchase.handedReturnables.isNotEmpty) ...[
            AppSpacing.verticalSm,
            const Text(
              PurchasesStrings.recordedHanded,
              style: AppTextStyles.sectionTitle,
            ),
            for (final returnable in purchase.handedReturnables)
              Text(
                PurchaseLabels.recordedHanded(returnable),
                style: AppTextStyles.body,
              ),
          ],
          if (underCost.isNotEmpty) ...[
            AppSpacing.verticalSm,
            const Text(
              PurchasesStrings.recordedUnderCost,
              style: AppTextStyles.sectionTitle,
            ),
            for (final product in underCost) ...[
              Text(product.name, style: AppTextStyles.bodyStrong),
              for (final warning in product.underCost)
                Text(
                  PurchaseLabels.underCost(warning),
                  style: AppTextStyles.body,
                ),
            ],
          ],
          AppSpacing.verticalSm,
          FilledButton(
            autofocus: true,
            onPressed: onNewPurchase,
            child: const Text(PurchasesStrings.newPurchase),
          ),
        ],
      ),
    );
  }
}
