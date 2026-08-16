import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product_with_packagings.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/organisms/catalog_product_card.dart';

/// The list itself, or the reason it is empty.
///
/// Two empty cases, deliberately not merged: **the catalog has no products** and
/// **the filter excluded everything** are different situations and need different
/// sentences. Collapsing them would tell a shopkeeper whose catalog is fine that she
/// has no products.
class CatalogList extends StatelessWidget {
  const CatalogList({
    required this.entries,
    required this.emptyMessage,
    required this.onEdit,
    required this.onToggleActive,
    this.highlightedProductId,
    super.key,
  });

  final List<ProductWithPackagings> entries;
  final String emptyMessage;
  final String? highlightedProductId;
  final ValueChanged<String> onEdit;
  final void Function(String productId, bool isActive) onToggleActive;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return Center(
        child: Padding(
          padding: AppSpacing.paddingXl,
          child: Text(
            emptyMessage,
            style: AppTextStyles.bodySecondary,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return ListView.separated(
      padding: AppSpacing.verticalPaddingMd,
      itemCount: entries.length,
      separatorBuilder: (context, index) => AppSpacing.verticalMd,
      itemBuilder: (context, index) {
        final entry = entries[index];
        return CatalogProductCard(
          entry: entry,
          isHighlighted: entry.product.id == highlightedProductId,
          onEdit: () => onEdit(entry.product.id),
          onToggleActive: (isActive) =>
              onToggleActive(entry.product.id, isActive),
        );
      },
    );
  }
}
