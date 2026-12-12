import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/customers/constants/customers_strings.dart';
import 'package:licoreria_system/features/customers/domain/entities/customer.dart';
import 'package:licoreria_system/features/customers/presentation/forms/customer_labels.dart';

/// One customer in the list: the name, the phone that tells two of the same
/// name apart, what needs attention, and what they owe.
class CustomerListRow extends StatelessWidget {
  const CustomerListRow({
    required this.customer,
    required this.isSelected,
    required this.onTap,
    super.key,
  });

  final Customer customer;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (note, noteColor) = switch (customer) {
      Customer(isOverLimit: true) => (
        CustomersStrings.chipOverLimit,
        AppColors.warning,
      ),
      Customer(tabEnabled: false) => (
        CustomersStrings.chipNoTab,
        AppColors.textMuted,
      ),
      _ => (null, null),
    };
    return Material(
      color: isSelected ? AppColors.selectedSurface : AppColors.surface,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: AppSpacing.listRowPadding,
          child: Row(
            spacing: AppSpacing.md,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      customer.name,
                      style: AppTextStyles.bodyStrong,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (customer.phone case final phone?)
                      Text(phone, style: AppTextStyles.caption),
                  ],
                ),
              ),
              if (note != null)
                Text(
                  note,
                  style: AppTextStyles.label.copyWith(color: noteColor),
                ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    CustomerLabels.balance(customer.tabBalance),
                    style: AppTextStyles.caption,
                  ),
                  if (customer.tabBalance != 0)
                    Text(
                      Money.format(customer.tabBalance.abs()),
                      style: AppTextStyles.price,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
