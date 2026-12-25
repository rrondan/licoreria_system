import 'package:flutter/material.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/forms/text_limits.dart';
import 'package:licoreria_system/core/design_system/forms/validated_submit.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/design_system/widgets/choice_button.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/presentation/bloc/quick_add_bloc.dart';
import 'package:licoreria_system/features/catalog/presentation/forms/catalog_field_validators.dart';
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
///
/// Laid out for 1366×768 (ADR-0038): the categories are buttons, all in view
/// and one click each, and price, chilling and surcharge share one row,
/// because they are one decision — what this costs, cold or not.
class QuickAddForm extends StatefulWidget {
  const QuickAddForm({
    required this.state,
    required this.onBarcodeChanged,
    required this.onNameChanged,
    required this.onCategorySelected,
    required this.onPriceChanged,
    required this.onChillableToggled,
    required this.onSurchargeChanged,
    required this.onSubmitted,
    this.submitLabel = CatalogStrings.saveProduct,
    this.onCancelled,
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
  final String submitLabel;

  /// Shown as "Cancelar" beside the save button when given. Bulk load has its
  /// own way out, "Salir", in the bar.
  final VoidCallback? onCancelled;

  static const Widget _inheritedBadge = InfoChip(
    label: CatalogStrings.bulkLoadInheritedBadge,
    background: AppColors.inheritedBadge,
  );

  @override
  State<QuickAddForm> createState() => _QuickAddFormState();
}

/// Holds the `Form` — ADR-0039: every field is checked on Save, each error
/// under its field, and [QuickAddForm.onSubmitted] is called only when all of
/// them pass. The BLoC keeps its own check as the guard behind it; what it
/// reports that belongs to no field (a barcode already in use, a failed save)
/// sits above the buttons.
class _QuickAddFormState extends State<QuickAddForm> {
  final _formKey = GlobalKey<FormState>();

  void _submit() {
    if (!_formKey.currentState!.validateAndFocusFirstError()) return;
    widget.onSubmitted();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    const inheritedBadge = QuickAddForm._inheritedBadge;
    final anyInherited =
        state.categoryIsInherited || state.chillableIsInherited;

    // One subtree per entry. The text fields take `initialValue`, which a
    // `TextFormField` reads once, at creation — so when a chained save resets
    // the state to a blank entry, the previous product's text stayed on
    // screen while the BLoC held empty values, and the next save failed with
    // "name required" over a field that looked full (first Windows
    // walkthrough, 2026-12-08). `saveToken` only moves on a successful save,
    // so keying on it rebuilds the fields exactly then and never mid-typing.
    // The Form sits outside the keyed subtree: a GlobalKey inside it would be
    // carried over to the new subtree with its fields' state, and the reset
    // above would keep the old text.
    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteractionIfError,
      child: KeyedSubtree(
        key: ValueKey(state.saveToken),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Only the unknown-barcode flow (BR-93) pre-fills a barcode; the
            // "Nuevo producto" button and every chained bulk-load entry start
            // with none, so this is exactly the case that needs explaining.
            if (state.barcode != null && !state.chained) ...[
              DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppColors.warningSurface,
                  borderRadius: AppSpacing.borderRadiusMd,
                ),
                child: Padding(
                  padding: AppSpacing.paddingMd,
                  child: Text(
                    CatalogStrings.quickAddIntro,
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.warning,
                    ),
                  ),
                ),
              ),
              AppSpacing.verticalLg,
            ],
            TextFormField(
              key: const ValueKey('quick_add_barcode'),
              initialValue: state.barcode ?? '',
              // Bulk load walks the shop with the scanner, so each entry starts
              // where the next scan lands. Anywhere else the barcode is either
              // already filled in (BR-93) or optional, and the name comes first.
              autofocus: state.chained,
              maxLength: TextLimits.barcode,
              buildCounter: TextLimits.counter,
              decoration: const InputDecoration(
                labelText: CatalogStrings.quickAddBarcodeLabel,
              ),
              onChanged: widget.onBarcodeChanged,
            ),
            AppSpacing.verticalLg,
            TextFormField(
              key: const ValueKey('quick_add_name'),
              initialValue: state.name,
              autofocus: !state.chained,
              maxLength: TextLimits.name,
              buildCounter: TextLimits.counter,
              decoration: const InputDecoration(
                labelText: CatalogStrings.nameLabel,
              ),
              validator: CatalogFieldValidators.name,
              onChanged: widget.onNameChanged,
            ),
            AppSpacing.verticalLg,
            Row(
              children: [
                const Text(
                  CatalogStrings.categoryLabel,
                  style: AppTextStyles.label,
                ),
                // Inherited from the previous entry until she touches it —
                // 2026-08-16 decision: an invisible default is a default
                // nobody reviews.
                if (state.categoryIsInherited) ...[
                  AppSpacing.horizontalSm,
                  inheritedBadge,
                ],
              ],
            ),
            AppSpacing.verticalSm,
            // The buttons are not a text field, so the form field around them
            // carries the error and writes it under them (ADR-0039). It reads
            // the BLoC's choice, which may not come from a press on this field
            // (the one inherited in bulk load).
            FormField<String>(
              validator: (_) =>
                  CatalogFieldValidators.category(widget.state.categoryId),
              builder: (field) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    key: const ValueKey('quick_add_category'),
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final category in state.categories)
                        ChoiceButton(
                          key: ValueKey('quick_add_category_${category.id}'),
                          label: category.name,
                          isSelected: category.id == state.categoryId,
                          onPressed: () {
                            field.didChange(category.id);
                            widget.onCategorySelected(category.id);
                          },
                        ),
                    ],
                  ),
                  if (field.errorText case final error?) ...[
                    AppSpacing.verticalXs,
                    Text(error, style: AppTextStyles.error),
                  ],
                ],
              ),
            ),
            AppSpacing.verticalLg,
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    key: const ValueKey('quick_add_price'),
                    initialValue: state.priceInput,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: CatalogStrings.quickAddPriceLabel,
                      prefixText: '${AppStrings.currencySymbol} ',
                    ),
                    validator: CatalogFieldValidators.price,
                    onChanged: widget.onPriceChanged,
                  ),
                ),
                AppSpacing.horizontalLg,
                Expanded(
                  child: SwitchListTile(
                    key: const ValueKey('quick_add_chillable'),
                    contentPadding: EdgeInsets.zero,
                    title: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Flexible(
                          child: Text(CatalogStrings.isChillableLabel),
                        ),
                        if (state.chillableIsInherited) ...[
                          AppSpacing.horizontalSm,
                          inheritedBadge,
                        ],
                      ],
                    ),
                    value: state.isChillable,
                    onChanged: widget.onChillableToggled,
                  ),
                ),
                AppSpacing.horizontalLg,
                Expanded(
                  child: state.isChillable
                      ? TextFormField(
                          key: const ValueKey('quick_add_surcharge'),
                          initialValue: state.surchargeInput,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: CatalogStrings.chilledSurchargeLabel,
                            prefixText: '${AppStrings.currencySymbol} ',
                          ),
                          validator: CatalogFieldValidators.surcharge,
                          onChanged: widget.onSurchargeChanged,
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
            if (anyInherited) ...[
              AppSpacing.verticalLg,
              const Text.rich(
                TextSpan(
                  children: [
                    WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child: inheritedBadge,
                    ),
                    WidgetSpan(child: AppSpacing.horizontalXs),
                    TextSpan(text: CatalogStrings.bulkLoadInheritedHelp),
                  ],
                ),
                style: AppTextStyles.bodySmall,
              ),
            ],
            // What the BLoC reports that belongs to no field: a barcode already
            // in use, a failed save (ADR-0039 rule 6).
            if (state.errorMessage case final error?) ...[
              AppSpacing.verticalLg,
              Text(error, style: AppTextStyles.error),
            ],
            AppSpacing.verticalXl,
            Row(
              children: [
                if (widget.onCancelled case final cancel?) ...[
                  OutlinedButton(
                    onPressed: state.isSaving ? null : cancel,
                    child: const Text(AppStrings.cancel),
                  ),
                  AppSpacing.horizontalMd,
                ],
                Expanded(
                  child: FilledButton(
                    key: const ValueKey('quick_add_submit'),
                    onPressed: state.isSaving ? null : _submit,
                    child: Text(
                      state.isSaving
                          ? CatalogStrings.loading
                          : widget.submitLabel,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
