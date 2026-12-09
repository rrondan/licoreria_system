import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product_with_packagings.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/atoms.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/molecules.dart';

/// One product and everything it is sold in.
///
/// An **organism**: feature-specific, and the level allowed to know about a BLoC —
/// though this one does not need to, because the page passes it what to show.
///
/// Highlighting exists for one flow: a barcode was scanned, one product matched, and
/// the list is still showing everything. Without it she would have to find the row
/// herself, which is the opposite of what scanning is for.
class CatalogProductCard extends StatelessWidget {
  const CatalogProductCard({
    required this.entry,
    required this.onEdit,
    required this.onToggleActive,
    this.isHighlighted = false,
    super.key,
  });

  final ProductWithPackagings entry;
  final bool isHighlighted;
  final VoidCallback onEdit;
  final ValueChanged<bool> onToggleActive;

  @override
  Widget build(BuildContext context) {
    final product = entry.product;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: AppSpacing.borderRadiusMd,
        side: BorderSide(
          color: isHighlighted ? AppColors.focus : AppColors.border,
          width: isHighlighted ? 2 : 1,
        ),
      ),
      child: Padding(
        padding: AppSpacing.paddingLg,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(product.name, style: AppTextStyles.cardTitle),
                ),
                AppSpacing.horizontalMd,
                StockBadge(
                  currentStock: product.currentStock,
                  reorderLevel: product.reorderLevel,
                ),
                IconButton(
                  tooltip: CatalogStrings.editProduct,
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: onEdit,
                ),
                IconButton(
                  tooltip: product.isActive
                      ? CatalogStrings.deactivateProduct
                      : CatalogStrings.reactivateProduct,
                  icon: Icon(
                    product.isActive
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                  onPressed: () => onToggleActive(!product.isActive),
                ),
              ],
            ),
            AppSpacing.verticalSm,
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xxs,
              children: [
                if (!product.isActive)
                  const InfoChip(
                    label: CatalogStrings.inactive,
                    color: AppColors.inactive,
                  ),
                if (product.isReturnable)
                  const InfoChip(
                    label: CatalogStrings.returnable,
                    color: AppColors.returnable,
                    background: AppColors.returnableSurface,
                  ),
                if (product.isChillable)
                  const InfoChip(
                    label: CatalogStrings.chillable,
                    color: AppColors.chilled,
                    background: AppColors.chilledSurface,
                  ),
              ],
            ),
            const Divider(height: AppSpacing.xl),
            const Text(
              CatalogStrings.packagingsLabel,
              style: AppTextStyles.label,
            ),
            for (final packaging in entry.packagings)
              PackagingRow(packaging: packaging),
          ],
        ),
      ),
    );
  }
}
