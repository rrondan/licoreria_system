import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product_with_packagings.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/atoms.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/molecules.dart';

/// The selected product, beside the table: what it is, how much there is, and
/// everything it is sold in (ADR-0038).
///
/// The table answers "which one"; this pane answers "what about it". Splitting
/// them is what lets the table be one line per product — the packagings that
/// made every product a tall card before are shown here, for one product at a
/// time.
///
/// The two actions are at the bottom, always in the same place: Editar, the
/// common one, wide and filled; Desactivar beside it, outlined.
class CatalogDetailPane extends StatelessWidget {
  const CatalogDetailPane({
    required this.entry,
    required this.categoryName,
    required this.onEdit,
    required this.onToggleActive,
    super.key,
  });

  /// `null` when the table is empty.
  final ProductWithPackagings? entry;
  final String categoryName;
  final VoidCallback onEdit;
  final ValueChanged<bool> onToggleActive;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: AppSpacing.detailPaneWidth,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(left: BorderSide(color: AppColors.border)),
        ),
        child: switch (entry) {
          null => const Center(
            child: Padding(
              padding: AppSpacing.paddingXl,
              child: Text(
                CatalogStrings.noProductSelected,
                style: AppTextStyles.bodySecondary,
                textAlign: TextAlign.center,
              ),
            ),
          ),
          final ProductWithPackagings shown => _Detail(
            entry: shown,
            categoryName: categoryName,
            onEdit: onEdit,
            onToggleActive: onToggleActive,
          ),
        },
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({
    required this.entry,
    required this.categoryName,
    required this.onEdit,
    required this.onToggleActive,
  });

  final ProductWithPackagings entry;
  final String categoryName;
  final VoidCallback onEdit;
  final ValueChanged<bool> onToggleActive;

  @override
  Widget build(BuildContext context) {
    final product = entry.product;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: AppSpacing.paddingXl,
            children: [
              if (categoryName.isNotEmpty)
                Text(categoryName, style: AppTextStyles.caption),
              AppSpacing.verticalXxs,
              Text(product.name, style: AppTextStyles.sectionTitle),
              AppSpacing.verticalSm,
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xxs,
                children: [
                  if (StockBadge.showsFor(
                    currentStock: product.currentStock,
                    reorderLevel: product.reorderLevel,
                  ))
                    StockBadge(
                      currentStock: product.currentStock,
                      reorderLevel: product.reorderLevel,
                    ),
                  if (!product.isActive)
                    const InfoChip(
                      label: CatalogStrings.inactive,
                      color: AppColors.inactive,
                    ),
                  if (product.isChillable)
                    const InfoChip(
                      label: CatalogStrings.chillable,
                      color: AppColors.chilled,
                      background: AppColors.chilledSurface,
                    ),
                  if (product.isReturnable)
                    const InfoChip(
                      label: CatalogStrings.returnable,
                      color: AppColors.returnable,
                      background: AppColors.returnableSurface,
                    ),
                ],
              ),
              AppSpacing.verticalLg,
              Row(
                children: [
                  Expanded(
                    child: StatTile(
                      label: CatalogStrings.stockLabel,
                      value: Money.formatQuantity(product.currentStock),
                      unit: CatalogStrings.baseUnits,
                    ),
                  ),
                  AppSpacing.horizontalMd,
                  Expanded(
                    child: StatTile(
                      label: CatalogStrings.reorderLevelLabel,
                      value: Money.formatQuantity(product.reorderLevel),
                      unit: CatalogStrings.baseUnits,
                    ),
                  ),
                ],
              ),
              AppSpacing.verticalXl,
              const Text(
                CatalogStrings.packagingsLabel,
                style: AppTextStyles.cardTitle,
              ),
              AppSpacing.verticalSm,
              for (final packaging in entry.packagings) ...[
                PackagingRow(key: ValueKey(packaging.id), packaging: packaging),
                AppSpacing.verticalSm,
              ],
            ],
          ),
        ),
        const Divider(),
        Padding(
          padding: AppSpacing.paddingLg,
          child: Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: onEdit,
                  child: const Text(CatalogStrings.editProduct),
                ),
              ),
              AppSpacing.horizontalMd,
              OutlinedButton(
                onPressed: () => onToggleActive(!product.isActive),
                child: Text(
                  product.isActive
                      ? CatalogStrings.deactivateProduct
                      : CatalogStrings.reactivateProduct,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
