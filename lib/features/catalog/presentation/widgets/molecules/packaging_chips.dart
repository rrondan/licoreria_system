import 'package:flutter/material.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_type.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/atoms.dart';

/// What qualifies a packaging, as pills — the one place both the packaging
/// card and the product form's packagings table draw them (PR #3 review S7).
///
/// The table has columns for the default, the type and the surcharge, so it
/// shows only what has no column: "Base" ([isBase]) and "Inactiva". The card
/// has no columns, so [detailed] adds the rest: "Por defecto", "Solo compra"
/// and the chilled surcharge.
class PackagingChips extends StatelessWidget {
  const PackagingChips({
    required this.packaging,
    this.isBase = false,
    this.detailed = false,
    this.trailing = const [],
    super.key,
  });

  final Packaging packaging;

  /// The factor-1 packaging, which INV-02 forbids removing.
  final bool isBase;

  /// Adds the default, purchase-only and surcharge pills.
  final bool detailed;

  /// Laid out after the pills in the same run, such as the card's barcode.
  final List<Widget> trailing;

  @override
  Widget build(BuildContext context) {
    final surcharge = packaging.chilledSurcharge;
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xxs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (isBase)
          const InfoChip(
            label: CatalogStrings.basePackagingBadge,
            color: AppColors.onDefaultBadge,
            background: AppColors.defaultBadge,
          ),
        if (detailed && packaging.isDefault)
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
        if (detailed && packaging.type == PackagingType.purchase)
          const InfoChip(label: CatalogStrings.purchaseOnly),
        if (detailed && packaging.offersChilling && surcharge != null)
          InfoChip(
            label: AppStrings.replace(CatalogStrings.chilledSurcharge, {
              'amount': Money.format(surcharge),
            }),
            color: AppColors.chilled,
            background: AppColors.chilledSurface,
          ),
        ...trailing,
      ],
    );
  }
}
