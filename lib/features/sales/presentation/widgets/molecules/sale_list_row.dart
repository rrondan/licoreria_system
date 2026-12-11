import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale.dart';
import 'package:licoreria_system/features/sales/presentation/forms/sale_labels.dart';
import 'package:licoreria_system/features/sales/presentation/widgets/atoms.dart';

/// One sale in the Ventas list: its number, when, who and how it was paid,
/// and its total. A voided sale stays, marked, with its total struck through
/// (BR-25, BR-102).
class SaleListRow extends StatelessWidget {
  const SaleListRow({
    required this.sale,
    required this.isSelected,
    required this.onTap,
    super.key,
  });

  final Sale sale;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final time = DateFormat.Hm().format(
      DateTime.fromMillisecondsSinceEpoch(sale.occurredAt),
    );
    final muted = sale.isVoided;
    return Material(
      color: isSelected ? AppColors.selectedSurface : AppColors.surface,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: AppSpacing.listRowPadding,
          child: Row(
            children: [
              SizedBox(
                width: AppSpacing.compactColumnWidth,
                child: Text(
                  AppStrings.replace(SalesStrings.receiptNumber, {
                    'number': '${sale.receiptNumber}',
                  }),
                  style: AppTextStyles.bodyStrong,
                ),
              ),
              SizedBox(
                width: AppSpacing.compactColumnWidth,
                child: Text(time, style: AppTextStyles.bodySecondary),
              ),
              Expanded(
                child: Text(
                  [
                    sale.userName,
                    SaleLabels.payments(sale.payments),
                  ].join(AppStrings.detailSeparator),
                  style: AppTextStyles.bodySecondary,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (muted) ...[
                const SaleChip.danger(label: SalesStrings.voidedChip),
                AppSpacing.horizontalMd,
              ],
              Text(
                Money.format(sale.total),
                style: muted
                    ? AppTextStyles.price.copyWith(
                        color: AppColors.textMuted,
                        decoration: TextDecoration.lineThrough,
                      )
                    : AppTextStyles.price,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
