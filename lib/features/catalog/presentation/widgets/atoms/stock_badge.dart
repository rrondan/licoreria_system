import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';

/// A product's stock state, as the pill in the catalog's "Estado" column.
///
/// The figure itself lives in the "Stock" column next to it (ADR-0038); this
/// says what the figure means. Healthy stock has **no pill**: a column of
/// "OK" labels is noise that hides the three that matter.
///
/// ADR-0037 rule 4: warning for low, danger for zero, and **solid** danger for
/// negative — the loudest badge in the palette, because negative stock is
/// information she must not miss rather than an error to hide (BR-23).
class StockBadge extends StatelessWidget {
  const StockBadge({
    required this.currentStock,
    required this.reorderLevel,
    super.key,
  });

  final int currentStock;
  final int reorderLevel;

  /// Whether a badge would show at all, so a caller laying pills out in a
  /// `Wrap` can leave out the empty one rather than reserve a gap for it.
  static bool showsFor({
    required int currentStock,
    required int reorderLevel,
  }) => currentStock <= 0 || currentStock <= reorderLevel;

  @override
  Widget build(BuildContext context) {
    final pill = switch (currentStock) {
      < 0 => (
        CatalogStrings.negativeStock,
        AppColors.onDanger,
        AppColors.stockEmpty,
      ),
      0 => (
        CatalogStrings.outOfStock,
        AppColors.stockEmpty,
        AppColors.dangerSurface,
      ),
      _ when currentStock <= reorderLevel => (
        CatalogStrings.belowReorderLevel,
        AppColors.stockLow,
        AppColors.warningSurface,
      ),
      _ => null,
    };
    if (pill == null) return const SizedBox.shrink();
    final (label, foreground, fill) = pill;

    // Painted here rather than through `InfoChip`, so this stays an atom
    // (ADR-0011 rule 1: an atom composes no in-house component).
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: AppSpacing.borderRadiusSm,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xxxs,
        ),
        child: Text(
          label,
          style: AppTextStyles.badge.copyWith(color: foreground),
        ),
      ),
    );
  }
}
