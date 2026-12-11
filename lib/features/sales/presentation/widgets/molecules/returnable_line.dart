import 'package:flutter/material.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/presentation/widgets/atoms.dart';

/// One returnable type of a cart line, in columns: its name, "trae 8 de 12",
/// a pip per empty, and what it costs — "4 depósitos · S/ 8.00", or "Devuelve
/// todo" (BR-32, BR-33). Read without reading (2026-12-10 redesign).
class ReturnableLine extends StatelessWidget {
  const ReturnableLine({
    required this.name,
    required this.carried,
    required this.brought,
    required this.deposit,
    super.key,
  });

  final String name;
  final int carried;
  final int brought;

  /// The deposit for one, in céntimos.
  final int deposit;

  @override
  Widget build(BuildContext context) {
    final charged = carried - brought;
    final amount = Money.format(charged * deposit);
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: AppSpacing.xxl - AppSpacing.xxs,
      ),
      child: Row(
        children: [
          SizedBox(
            width: AppSpacing.returnableNameWidth,
            child: Text(
              name,
              style: AppTextStyles.label.copyWith(color: AppColors.returnable),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          AppSpacing.horizontalMd,
          SizedBox(
            width: AppSpacing.labelColumnWidth,
            child: Text.rich(
              TextSpan(
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textPrimary,
                ),
                children: [
                  const TextSpan(text: SalesStrings.bringsPrefix),
                  TextSpan(
                    text: Money.formatQuantity(brought),
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextSpan(
                    text: AppStrings.replace(SalesStrings.bringsOf, {
                      'carried': Money.formatQuantity(carried),
                    }),
                  ),
                ],
              ),
            ),
          ),
          AppSpacing.horizontalMd,
          Expanded(
            child: ReturnablePips(brought: brought, charged: charged),
          ),
          AppSpacing.horizontalMd,
          if (charged == 0)
            Text(
              SalesStrings.returnsAll,
              style: AppTextStyles.label.copyWith(color: AppColors.returnable),
            )
          else
            Text(
              charged == 1
                  ? AppStrings.replace(SalesStrings.depositsChargedOne, {
                      'amount': amount,
                    })
                  : AppStrings.replace(SalesStrings.depositsCharged, {
                      'count': Money.formatQuantity(charged),
                      'amount': amount,
                    }),
              style: AppTextStyles.price,
            ),
        ],
      ),
    );
  }
}
