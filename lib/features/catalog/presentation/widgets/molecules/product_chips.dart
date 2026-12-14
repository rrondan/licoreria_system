import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/atoms.dart';

/// What qualifies a product, as pills: pending review, inactive, chilled,
/// returnable — and, with [withStock], its stock state first.
///
/// One place for what the catalog table and the detail pane both show, so a
/// new attribute or a colour change lands on both (PR #3 review S7). The
/// colours are ADR-0037's semantic rules: chilled is always San Blas blue,
/// returnables are always green, and pending review is neutral like inactive,
/// because the warning colours already mean low stock.
///
/// Clipped rather than overflowing: a table cell is a fixed width, and a pill
/// cut at its edge is better than a stripe of overflow paint.
class ProductChips extends StatelessWidget {
  const ProductChips({
    required this.product,
    this.withStock = false,
    super.key,
  });

  final Product product;

  /// Leads with the stock badge, as the detail pane does. The table has its
  /// own "Estado" column for it.
  final bool withStock;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      // As tight as this, "Por revisar" and "Inactivo" share a line of the
      // table's attributes column at 1366 px.
      spacing: AppSpacing.xxs,
      // Tight, so two lines of pills fit inside a 40 px table row.
      runSpacing: AppSpacing.xxxs,
      clipBehavior: Clip.hardEdge,
      children: [
        if (withStock && StockBadge.showsFor(product))
          StockBadge(product: product),
        if (product.pendingReview)
          const InfoChip(
            label: CatalogStrings.pendingReview,
            color: AppColors.inactive,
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
    );
  }
}
