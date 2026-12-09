import 'package:flutter/material.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_returnable.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/atoms.dart';

/// "Envases que incluye": for each packaging, the envases a sale of it
/// carries — the jaba and its twelve bottles — as green chips (ADR-0037 rule:
/// returnables are always green), with a way to add one.
///
/// Before this section the links were only visible inside each packaging's
/// dialog, so checking that a jaba charges its bottles took a click per
/// packaging. Adding still goes through that dialog, which is where a link's
/// quantity is validated.
class ReturnableLinksPanel extends StatelessWidget {
  const ReturnableLinksPanel({
    required this.packagings,
    required this.linksByPackagingId,
    required this.returnableProducts,
    required this.onAdd,
    super.key,
  });

  final List<Packaging> packagings;
  final Map<String, List<PackagingReturnable>> linksByPackagingId;
  final List<Product> returnableProducts;

  /// Opens the packaging's dialog, where links are added and edited.
  final ValueChanged<Packaging> onAdd;

  String _nameOf(String productId) =>
      returnableProducts
          .where((product) => product.id == productId)
          .firstOrNull
          ?.name ??
      '';

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.borderRadiusLg,
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: AppSpacing.horizontalPaddingLg,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: AppSpacing.verticalPaddingMd,
              child: Text(
                CatalogStrings.returnablesSectionTitle,
                style: AppTextStyles.cardTitle,
              ),
            ),
            for (final packaging in packagings) ...[
              const Divider(),
              Padding(
                padding: AppSpacing.verticalPaddingSm,
                child: Row(
                  children: [
                    SizedBox(
                      width: AppSpacing.numericColumnWidth,
                      child: Text(
                        packaging.name,
                        style: AppTextStyles.bodyStrong,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Expanded(
                      child: Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          for (final link
                              in linksByPackagingId[packaging.id] ??
                                  const <PackagingReturnable>[])
                            InfoChip(
                              label: AppStrings.replace(
                                CatalogStrings.returnableLinkChip,
                                {
                                  'name': _nameOf(link.returnableProductId),
                                  'quantity': Money.formatQuantity(
                                    link.quantity,
                                  ),
                                },
                              ),
                              color: AppColors.returnable,
                              background: AppColors.returnableSurface,
                            ),
                          TextButton.icon(
                            onPressed: () => onAdd(packaging),
                            icon: const Icon(Icons.add),
                            label: const Text(CatalogStrings.addReturnableLink),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            AppSpacing.verticalXs,
          ],
        ),
      ),
    );
  }
}
