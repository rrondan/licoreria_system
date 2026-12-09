import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';

/// A product's stock, coloured by what it means.
///
/// Four states, and the fourth is the one that matters: **negative stock is shown,
/// not hidden** (BR-23). It means goods left the shelf without being recorded, which
/// is information the shopkeeper needs rather than an error to suppress — so it gets
/// the loudest colour in the palette rather than a clamp to zero.
class StockBadge extends StatelessWidget {
  const StockBadge({
    required this.currentStock,
    required this.reorderLevel,
    super.key,
  });

  final int currentStock;
  final int reorderLevel;

  @override
  Widget build(BuildContext context) {
    // ADR-0037: warning, danger, and **solid** danger for negative stock — the
    // loudest badge in the palette, because it is the one she must not miss.
    final (color, note, noteColor, noteFill) = switch (currentStock) {
      < 0 => (
        AppColors.stockEmpty,
        CatalogStrings.negativeStock,
        AppColors.onDanger,
        AppColors.stockEmpty,
      ),
      0 => (
        AppColors.stockEmpty,
        CatalogStrings.outOfStock,
        AppColors.stockEmpty,
        AppColors.dangerSurface,
      ),
      _ when currentStock <= reorderLevel => (
        AppColors.stockLow,
        CatalogStrings.belowReorderLevel,
        AppColors.stockLow,
        AppColors.warningSurface,
      ),
      _ => (AppColors.stockHealthy, null, null, null),
    };

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          Money.formatQuantity(currentStock),
          style: AppTextStyles.quantity.copyWith(color: color),
        ),
        AppSpacing.horizontalXxs,
        const Text(CatalogStrings.baseUnits, style: AppTextStyles.caption),
        if (note != null) ...[
          AppSpacing.horizontalSm,
          // Painted here rather than through `InfoChip`, so this stays an
          // atom (ADR-0011 rule 1: an atom composes no in-house component).
          DecoratedBox(
            decoration: BoxDecoration(
              color: noteFill,
              borderRadius: AppSpacing.borderRadiusSm,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xxxs,
              ),
              child: Text(
                note,
                style: AppTextStyles.badge.copyWith(color: noteColor),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
