import 'package:flutter/material.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/presentation/bloc/quick_add_bloc.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/atoms.dart';

/// The quick-add form's fields — BR-93, shared by the standalone screen and
/// bulk load mode.
///
/// Deliberately minimal: name, category, price, chilled toggle and its
/// surcharge. Every other field (`reorderLevel`, `isReturnable`, a second
/// packaging) is filled in later from the edit form — this is the "walk the
/// store scanning" path, not the "configure a product completely" one
/// (2026-08-16 decision). The surcharge field only exists in the tree when
/// [state] is chillable, following the same rule the product row already
/// applies: a field nobody can act on yet is not shown disabled, it is absent.
class QuickAddForm extends StatelessWidget {
  const QuickAddForm({
    required this.state,
    required this.onBarcodeChanged,
    required this.onNameChanged,
    required this.onCategorySelected,
    required this.onPriceChanged,
    required this.onChillableToggled,
    required this.onSurchargeChanged,
    required this.onSubmitted,
    super.key,
  });

  final QuickAddReady state;
  final ValueChanged<String> onBarcodeChanged;
  final ValueChanged<String> onNameChanged;
  final ValueChanged<String> onCategorySelected;
  final ValueChanged<String> onPriceChanged;
  final ValueChanged<bool> onChillableToggled;
  final ValueChanged<String> onSurchargeChanged;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    // One subtree per entry. The text fields take `initialValue`, which a
    // `TextFormField` reads once, at creation — so when a chained save resets
    // the state to a blank entry, the previous product's text stayed on
    // screen while the BLoC held empty values, and the next save failed with
    // "name required" over a field that looked full (first Windows
    // walkthrough, 2026-12-08). `saveToken` only moves on a successful save,
    // so keying on it rebuilds the fields exactly then and never mid-typing.
    return KeyedSubtree(
      key: ValueKey(state.saveToken),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Only the unknown-barcode flow (BR-93) pre-fills a barcode; the
          // "Nuevo producto" button and every chained bulk-load entry start
          // with none, so this is exactly the case that needs explaining.
          if (state.barcode != null) ...[
            const Text(
              CatalogStrings.quickAddIntro,
              style: AppTextStyles.bodySecondary,
            ),
            AppSpacing.verticalMd,
          ],
          if (state.errorMessage != null) ...[
            Text(state.errorMessage!, style: AppTextStyles.error),
            AppSpacing.verticalMd,
          ],
          TextFormField(
            key: const ValueKey('quick_add_barcode'),
            initialValue: state.barcode ?? '',
            // Bulk load walks the shop with the scanner, so each entry starts
            // where the next scan lands. Anywhere else the barcode is either
            // already filled in (BR-93) or optional, and the name comes first.
            autofocus: state.chained,
            decoration: const InputDecoration(
              labelText: CatalogStrings.quickAddBarcodeLabel,
            ),
            onChanged: onBarcodeChanged,
          ),
          AppSpacing.verticalMd,
          TextFormField(
            key: const ValueKey('quick_add_name'),
            initialValue: state.name,
            autofocus: !state.chained,
            decoration: const InputDecoration(
              labelText: CatalogStrings.nameLabel,
            ),
            onChanged: onNameChanged,
          ),
          AppSpacing.verticalMd,
          DropdownButtonFormField<String>(
            key: const ValueKey('quick_add_category'),
            initialValue: state.categoryId,
            decoration: InputDecoration(
              labelText: CatalogStrings.categoryLabel,
              // Heredada de la entrada anterior hasta que la toque — 2026-08-16
              // decision: an invisible default is a default nobody reviews.
              suffixIcon: state.categoryIsInherited
                  ? const Padding(
                      padding: EdgeInsets.only(right: AppSpacing.sm),
                      child: Center(
                        widthFactor: 1,
                        child: InfoChip(
                          label: CatalogStrings.bulkLoadInheritedBadge,
                          background: AppColors.inheritedBadge,
                        ),
                      ),
                    )
                  : null,
            ),
            items: [
              for (final category in state.categories)
                DropdownMenuItem(
                  value: category.id,
                  child: Text(category.name),
                ),
            ],
            onChanged: (value) {
              if (value != null) onCategorySelected(value);
            },
          ),
          AppSpacing.verticalMd,
          TextFormField(
            key: const ValueKey('quick_add_price'),
            initialValue: state.priceInput,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: CatalogStrings.quickAddPriceLabel,
              prefixText: '${AppStrings.currencySymbol} ',
            ),
            onChanged: onPriceChanged,
          ),
          AppSpacing.verticalMd,
          SwitchListTile(
            key: const ValueKey('quick_add_chillable'),
            contentPadding: EdgeInsets.zero,
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(CatalogStrings.isChillableLabel),
                if (state.chillableIsInherited) ...[
                  AppSpacing.horizontalSm,
                  const InfoChip(
                    label: CatalogStrings.bulkLoadInheritedBadge,
                    background: AppColors.inheritedBadge,
                  ),
                ],
              ],
            ),
            value: state.isChillable,
            onChanged: onChillableToggled,
          ),
          if (state.isChillable) ...[
            AppSpacing.verticalMd,
            TextFormField(
              key: const ValueKey('quick_add_surcharge'),
              initialValue: state.surchargeInput,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: CatalogStrings.chilledSurchargeLabel,
                prefixText: '${AppStrings.currencySymbol} ',
              ),
              onChanged: onSurchargeChanged,
            ),
          ],
          AppSpacing.verticalLg,
          FilledButton(
            key: const ValueKey('quick_add_submit'),
            onPressed: state.isSaving ? null : onSubmitted,
            child: Text(
              state.isSaving
                  ? CatalogStrings.loading
                  : CatalogStrings.saveProduct,
            ),
          ),
        ],
      ),
    );
  }
}
