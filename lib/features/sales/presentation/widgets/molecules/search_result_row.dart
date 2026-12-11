import 'package:flutter/material.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/domain/entities/sellable_packaging.dart';
import 'package:licoreria_system/features/sales/presentation/widgets/atoms.dart';

/// One name result: the product in bold, its packaging, "Por defecto" on the
/// packaging a scan would add, the stock on hand and the price. The
/// highlighted one is the one Enter adds: San Blas, with the selection bar.
class SearchResultRow extends StatelessWidget {
  const SearchResultRow({
    required this.packaging,
    required this.isHighlighted,
    required this.onPicked,
    super.key,
  });

  final SellablePackaging packaging;
  final bool isHighlighted;
  final VoidCallback onPicked;

  @override
  Widget build(BuildContext context) {
    final stock = packaging.currentStock;
    final stockColor = stock <= 0
        ? AppColors.stockEmpty
        : stock <= packaging.reorderLevel
        ? AppColors.stockLow
        : AppColors.textSecondary;
    return Material(
      color: isHighlighted ? AppColors.selectedSurface : AppColors.surface,
      child: InkWell(
        onTap: onPicked,
        canRequestFocus: false,
        child: Container(
          height: AppSpacing.formRowHeight,
          padding: const EdgeInsets.only(
            left: AppSpacing.lg + AppSpacing.xxs,
            right: AppSpacing.lg,
          ),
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
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: packaging.productName,
                        style: AppTextStyles.bodyStrong,
                      ),
                      TextSpan(
                        text:
                            '${AppStrings.detailSeparator}'
                            '${packaging.packagingName}',
                        style: AppTextStyles.bodySecondary,
                      ),
                    ],
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (packaging.isDefault) ...[
                AppSpacing.horizontalMd,
                const SaleChip.neutral(label: SalesStrings.defaultBadge),
              ],
              AppSpacing.horizontalMd,
              SizedBox(
                width: AppSpacing.labelColumnWidth,
                child: Text(
                  AppStrings.replace(SalesStrings.stockUnits, {
                    'count': Money.formatQuantity(stock),
                  }),
                  style: AppTextStyles.bodySmall.copyWith(color: stockColor),
                  textAlign: TextAlign.end,
                ),
              ),
              AppSpacing.horizontalMd,
              SizedBox(
                width: AppSpacing.numericColumnWidth,
                child: Text(
                  Money.format(packaging.price),
                  style: AppTextStyles.price,
                  textAlign: TextAlign.end,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
