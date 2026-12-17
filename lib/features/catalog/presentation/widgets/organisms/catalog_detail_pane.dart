import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product_with_packagings.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/atoms.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/molecules.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/organisms/packaging_card.dart';

/// The selected product, beside the table: what it is, how much there is, and
/// everything it is sold in (ADR-0038).
///
/// The table answers "which one"; this pane answers "what about it". Splitting
/// them is what lets the table be one line per product — the packagings that
/// made every product a tall card before are shown here, for one product at a
/// time.
///
/// The actions are at the bottom, always in the same place, in two rows. Above,
/// outlined, what is done to the stock of an active product: Contar and
/// Registrar salida. Below, Editar, the common one, wide and filled, and
/// beside it Desactivar or Reactivar.
class CatalogDetailPane extends StatelessWidget {
  const CatalogDetailPane({
    required this.entry,
    required this.categoryName,
    this.onEdit,
    this.onCount,
    this.onRecordExit,
    this.onToggleActive,
    super.key,
  });

  /// `null` when the table is empty.
  final ProductWithPackagings? entry;
  final String categoryName;

  /// All `null` for a user who cannot edit the catalog (BR-113): the buttons
  /// are not drawn at all, rather than drawn disabled.
  final VoidCallback? onEdit;

  /// The stocktake of the product (BR-65), offered while it is active.
  final VoidCallback? onCount;

  /// A stock exit of the product (BR-62), offered while it is active.
  final VoidCallback? onRecordExit;
  final ValueChanged<bool>? onToggleActive;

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
            onCount: onCount,
            onRecordExit: onRecordExit,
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
    required this.onCount,
    required this.onRecordExit,
    required this.onToggleActive,
  });

  final ProductWithPackagings entry;
  final String categoryName;
  final VoidCallback? onEdit;
  final VoidCallback? onCount;
  final VoidCallback? onRecordExit;
  final ValueChanged<bool>? onToggleActive;

  @override
  Widget build(BuildContext context) {
    final product = entry.product;
    final stockActions = [
      if (product.isActive) ...[
        if (onCount case final count?)
          Expanded(
            child: OutlinedButton(
              onPressed: count,
              child: const Text(CatalogStrings.countProduct),
            ),
          ),
        if (onRecordExit case final recordExit?)
          Expanded(
            child: OutlinedButton(
              onPressed: recordExit,
              child: const Text(CatalogStrings.recordStockExit),
            ),
          ),
      ],
    ];
    final productActions = [
      if (onEdit case final edit?)
        Expanded(
          child: FilledButton(
            onPressed: edit,
            child: const Text(CatalogStrings.editProduct),
          ),
        ),
      if (onToggleActive case final toggle?)
        OutlinedButton(
          onPressed: () => toggle(!product.isActive),
          child: Text(
            product.isActive
                ? CatalogStrings.deactivateProduct
                : CatalogStrings.reactivateProduct,
          ),
        ),
    ];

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
              ProductChips(product: product, withStock: true),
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
                PackagingCard(
                  key: ValueKey(packaging.id),
                  packaging: packaging,
                ),
                AppSpacing.verticalSm,
              ],
            ],
          ),
        ),
        if (stockActions.isNotEmpty || productActions.isNotEmpty) ...[
          const Divider(),
          Padding(
            padding: AppSpacing.paddingLg,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.md,
              children: [
                for (final actions in [stockActions, productActions])
                  if (actions.isNotEmpty)
                    Row(spacing: AppSpacing.md, children: actions),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
