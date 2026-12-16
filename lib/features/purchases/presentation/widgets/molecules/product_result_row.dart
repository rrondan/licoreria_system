import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchasable_product.dart';

/// A product the name filter found (BR-08). Enter adds the highlighted one;
/// a click adds any.
class ProductResultRow extends StatelessWidget {
  const ProductResultRow({
    required this.product,
    required this.isHighlighted,
    required this.onPicked,
    super.key,
  });

  final PurchasableProduct product;
  final bool isHighlighted;
  final VoidCallback onPicked;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isHighlighted ? AppColors.selectedSurface : AppColors.surface,
      child: InkWell(
        onTap: onPicked,
        hoverColor: AppColors.hoverOverlay,
        child: Container(
          height: AppSpacing.tableRowHeight,
          padding: AppSpacing.horizontalPaddingLg,
          alignment: Alignment.centerLeft,
          child: Text(
            product.name,
            style: AppTextStyles.body,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}
