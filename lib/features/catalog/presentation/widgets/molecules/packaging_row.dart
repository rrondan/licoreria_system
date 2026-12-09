import 'package:flutter/material.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_type.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/atoms.dart';

/// One packaging of a product, as a card in the catalog's detail pane: name and
/// factor on the left, its price large on the right, and what qualifies it
/// underneath (ADR-0038).
///
/// A **molecule**: it composes atoms and holds no BLoC dependency.
///
/// Three things are shown that the data model insists on and the screen must not
/// blur:
///
/// - The **factor**, because price does not derive from it (BR-02). `Unidad` at
///   S/4.00 and `Jaba x12` at S/45.00 are two independent prices, not a discount.
/// - The **chilled surcharge as its own figure**, because it does not scale with the
///   factor (BR-16) and because keeping it separate is what lets the store report
///   revenue from selling chilled alone (BR-18).
/// - The **absence of a barcode**, which is normal rather than missing data: most
///   shrink-wrapped packs carry none (BR-03).
class PackagingRow extends StatelessWidget {
  const PackagingRow({required this.packaging, super.key});

  final Packaging packaging;

  @override
  Widget build(BuildContext context) {
    final price = packaging.price;
    final barcode = packaging.barcode;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: AppSpacing.borderRadiusLg,
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: AppSpacing.paddingMd,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                // One rich text rather than two widgets and a Spacer: a loose
                // Flexible and a Spacer split the free room in half, which
                // left the price in the middle of the card.
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      text: packaging.name,
                      style: AppTextStyles.cardTitle,
                      children: [
                        const WidgetSpan(child: AppSpacing.horizontalXs),
                        TextSpan(
                          text: AppStrings.replace(
                            CatalogStrings.factorSuffix,
                            {'factor': '${packaging.factor}'},
                          ),
                          style: AppTextStyles.bodySecondary,
                        ),
                      ],
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                AppSpacing.horizontalMd,
                Text(
                  price == null ? CatalogStrings.noPrice : Money.format(price),
                  style: price == null
                      ? AppTextStyles.caption
                      : AppTextStyles.priceLarge,
                ),
              ],
            ),
            AppSpacing.verticalXs,
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xxs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (packaging.isDefault)
                  const InfoChip(
                    label: CatalogStrings.defaultPackaging,
                    color: AppColors.onDefaultBadge,
                    background: AppColors.defaultBadge,
                  ),
                if (!packaging.isActive)
                  const InfoChip(
                    label: CatalogStrings.inactivePackaging,
                    color: AppColors.inactive,
                  ),
                if (packaging.type == PackagingType.purchase)
                  const InfoChip(label: CatalogStrings.purchaseOnly),
                if (packaging.offersChilling)
                  InfoChip(
                    label: AppStrings.replace(CatalogStrings.chilledSurcharge, {
                      'amount': Money.format(packaging.chilledSurcharge!),
                    }),
                    color: AppColors.chilled,
                    background: AppColors.chilledSurface,
                  ),
                Text(
                  barcode == null
                      ? CatalogStrings.noBarcode
                      : AppStrings.replace(CatalogStrings.barcodeValue, {
                          'barcode': barcode,
                        }),
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
