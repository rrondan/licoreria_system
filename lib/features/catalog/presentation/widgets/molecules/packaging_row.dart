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

/// One packaging of a product: its name, factor, barcode and price.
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

    return Padding(
      padding: AppSpacing.verticalPaddingSm,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        packaging.name,
                        style: AppTextStyles.bodyStrong,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    AppSpacing.horizontalSm,
                    Text(
                      AppStrings.replace(CatalogStrings.factorSuffix, {
                        'factor': '${packaging.factor}',
                      }),
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
                AppSpacing.verticalXxs,
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xxs,
                  children: [
                    Text(
                      packaging.barcode ?? CatalogStrings.noBarcode,
                      style: AppTextStyles.caption,
                    ),
                    if (packaging.isDefault)
                      const InfoChip(
                        label: CatalogStrings.defaultPackaging,
                        color: AppColors.onDefaultBadge,
                        background: AppColors.defaultBadge,
                      ),
                    if (packaging.type == PackagingType.purchase)
                      const InfoChip(label: CatalogStrings.purchaseOnly),
                    if (packaging.offersChilling)
                      InfoChip(
                        label: AppStrings.replace(
                          CatalogStrings.chilledSurcharge,
                          {'amount': Money.format(packaging.chilledSurcharge!)},
                        ),
                        color: AppColors.chilled,
                        background: AppColors.chilledSurface,
                      ),
                  ],
                ),
              ],
            ),
          ),
          AppSpacing.horizontalMd,
          Text(
            price == null ? CatalogStrings.noPrice : Money.format(price),
            style: price == null
                ? AppTextStyles.caption
                : AppTextStyles.price,
          ),
        ],
      ),
    );
  }
}
