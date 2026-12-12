import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/atoms.dart';

/// What qualifies a product, as pills: inactive, chilled, returnable — and,
/// with [withStock], its stock state first.
///
/// One place for the trio the catalog table and the detail pane both show, so
/// a new attribute or a colour change lands on both (PR #3 review S7). The
/// colours are ADR-0037's semantic rules: chilled is always San Blas blue,
/// returnables are always green.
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
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xxs,
      clipBehavior: Clip.hardEdge,
      children: [
        if (withStock && StockBadge.showsFor(product))
          StockBadge(product: product),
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
