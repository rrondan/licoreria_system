import 'package:flutter/material.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/tab/tab_customer.dart';
import 'package:licoreria_system/features/sales/presentation/forms/sale_labels.dart';

/// One customer found at checkout: the name, the phone that tells two of the
/// same name apart, and what they owe. The highlighted one is the one Enter
/// picks.
class TabCustomerRow extends StatelessWidget {
  const TabCustomerRow({
    required this.customer,
    required this.isHighlighted,
    required this.onPicked,
    super.key,
  });

  final TabCustomer customer;
  final bool isHighlighted;
  final VoidCallback onPicked;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isHighlighted ? AppColors.selectedSurface : AppColors.surface,
      child: InkWell(
        onTap: onPicked,
        canRequestFocus: false,
        child: Container(
          height: AppSpacing.tableRowHeight,
          padding: AppSpacing.horizontalPaddingMd,
          decoration: BoxDecoration(
            border: Border(
              left: isHighlighted
                  ? const BorderSide(
                      color: AppColors.focus,
                      width: AppSpacing.selectionBarWidth,
                    )
                  : BorderSide.none,
              bottom: const BorderSide(color: AppColors.divider),
            ),
          ),
          child: Row(
            spacing: AppSpacing.md,
            children: [
              Expanded(
                child: Text(
                  [
                    customer.name,
                    if (customer.phone case final phone?) phone,
                  ].join(AppStrings.detailSeparator),
                  style: AppTextStyles.bodyStrong,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                SaleLabels.balance(customer.balance),
                style: AppTextStyles.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
