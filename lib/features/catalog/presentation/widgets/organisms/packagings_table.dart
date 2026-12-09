import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_type.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/atoms.dart';

/// A product's packagings as a table, in the product form (ADR-0038): every
/// figure that tells two packagings apart in its own column, so "Unidad
/// S/ 4.00" and "Jaba x12 S/ 45.00" are read side by side rather than parsed
/// out of a subtitle.
///
/// The price and the chilled surcharge get separate columns because they are
/// separate figures: the surcharge does not scale with the factor (BR-16).
/// Every row opens the packaging dialog; the base packaging carries a "Base"
/// pill, and INV-02 forbids removing it, so its dialog offers no deactivation.
class PackagingsTable extends StatelessWidget {
  const PackagingsTable({
    required this.packagings,
    required this.basePackagingId,
    required this.onAdd,
    required this.onEdit,
    super.key,
  });

  final List<Packaging> packagings;
  final String? basePackagingId;
  final VoidCallback onAdd;

  /// Tapping anywhere on a row. Activating and deactivating live in the
  /// dialog it opens.
  final ValueChanged<Packaging> onEdit;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.borderRadiusLg,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: AppSpacing.listRowPadding,
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    CatalogStrings.packagingsLabel,
                    style: AppTextStyles.cardTitle,
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.add),
                  label: const Text(CatalogStrings.addPackaging),
                ),
              ],
            ),
          ),
          const Padding(
            padding: AppSpacing.verticalPaddingSm,
            child: _Columns(
              name: Text(
                CatalogStrings.columnName,
                style: AppTextStyles.columnHeader,
              ),
              factor: Text(
                CatalogStrings.columnFactor,
                style: AppTextStyles.columnHeader,
              ),
              barcode: Text(
                CatalogStrings.columnBarcode,
                style: AppTextStyles.columnHeader,
              ),
              price: Text(
                CatalogStrings.columnPrice,
                style: AppTextStyles.columnHeader,
              ),
              surcharge: Text(
                CatalogStrings.columnChilledSurcharge,
                style: AppTextStyles.columnHeader,
              ),
              type: Text(
                CatalogStrings.columnType,
                style: AppTextStyles.columnHeader,
              ),
              isDefault: Text(
                CatalogStrings.columnDefault,
                style: AppTextStyles.columnHeader,
              ),
              trailing: SizedBox.shrink(),
            ),
          ),
          for (final packaging in packagings) ...[
            const Divider(),
            _PackagingRow(
              key: ValueKey(packaging.id),
              packaging: packaging,
              isBase: packaging.id == basePackagingId,
              onEdit: () => onEdit(packaging),
            ),
          ],
          const Divider(),
          const Padding(
            padding: AppSpacing.listRowPadding,
            child: Text(
              CatalogStrings.basePackagingHint,
              style: AppTextStyles.caption,
            ),
          ),
        ],
      ),
    );
  }
}

/// The column layout, shared by the header and every row.
class _Columns extends StatelessWidget {
  const _Columns({
    required this.name,
    required this.factor,
    required this.barcode,
    required this.price,
    required this.surcharge,
    required this.type,
    required this.isDefault,
    required this.trailing,
  });

  final Widget name;
  final Widget factor;
  final Widget barcode;
  final Widget price;
  final Widget surcharge;
  final Widget type;
  final Widget isDefault;

  /// The row's chevron: it says the row opens something.
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    Widget cell(Widget child, {double? width, Alignment? align}) {
      final padded = Padding(
        padding: AppSpacing.cellPadding,
        child: Align(alignment: align ?? Alignment.centerLeft, child: child),
      );
      return width == null
          ? Expanded(child: padded)
          : SizedBox(width: width, child: padded);
    }

    return Row(
      children: [
        cell(name),
        cell(
          factor,
          width: AppSpacing.compactColumnWidth,
          align: Alignment.centerRight,
        ),
        cell(barcode, width: AppSpacing.barcodeColumnWidth),
        cell(
          price,
          width: AppSpacing.numericColumnWidth,
          align: Alignment.centerRight,
        ),
        cell(
          surcharge,
          width: AppSpacing.numericColumnWidth,
          align: Alignment.centerRight,
        ),
        cell(type, width: AppSpacing.statusColumnWidth),
        cell(
          isDefault,
          width: AppSpacing.numericColumnWidth,
          align: Alignment.center,
        ),
        cell(
          trailing,
          width: AppSpacing.chevronColumnWidth,
          align: Alignment.centerRight,
        ),
      ],
    );
  }
}

class _PackagingRow extends StatelessWidget {
  const _PackagingRow({
    required this.packaging,
    required this.isBase,
    required this.onEdit,
    super.key,
  });

  final Packaging packaging;
  final bool isBase;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final price = packaging.price;
    final surcharge = packaging.chilledSurcharge;
    final barcode = packaging.barcode;
    // An inactive packaging stays in the table, since it keeps its history,
    // but reads as set aside: its figures in muted text, the pill says why.
    final muted = !packaging.isActive;
    TextStyle tone(TextStyle style) =>
        muted ? style.copyWith(color: AppColors.textMuted) : style;

    // The whole row is the edit target (ADR-0038). A button per row was a
    // small target that jumped sideways whenever a second action sat next to
    // it, and the action is the same on every row anyway.
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onEdit,
        hoverColor: AppColors.hoverOverlay,
        child: Semantics(
          button: true,
          label: '${CatalogStrings.editPackagingTitle} ${packaging.name}',
          child: SizedBox(
            height: AppSpacing.formRowHeight,
            child: _Columns(
              name: Row(
                children: [
                  Flexible(
                    child: Text(
                      packaging.name,
                      style: tone(AppTextStyles.bodyStrong),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  AppSpacing.horizontalXs,
                  if (isBase)
                    const InfoChip(
                      label: CatalogStrings.basePackagingBadge,
                      color: AppColors.onDefaultBadge,
                      background: AppColors.defaultBadge,
                    ),
                  if (muted)
                    const InfoChip(
                      label: CatalogStrings.inactivePackaging,
                      color: AppColors.inactive,
                    ),
                ],
              ),
              factor: Text(
                Money.formatQuantity(packaging.factor),
                style: tone(AppTextStyles.quantity),
              ),
              barcode: Text(
                barcode ?? CatalogStrings.noBarcode,
                style: barcode == null
                    ? AppTextStyles.bodySecondary
                    : tone(AppTextStyles.body),
              ),
              price: Text(
                price == null ? CatalogStrings.noValue : Money.format(price),
                style: price == null
                    ? AppTextStyles.bodySecondary
                    : tone(AppTextStyles.price),
              ),
              surcharge: Text(
                surcharge == null
                    ? CatalogStrings.noValue
                    : Money.format(surcharge),
                style: surcharge == null
                    ? AppTextStyles.bodySecondary
                    : tone(AppTextStyles.quantity),
              ),
              type: Text(switch (packaging.type) {
                PackagingType.purchase => CatalogStrings.typePurchase,
                PackagingType.sale => CatalogStrings.typeSale,
                PackagingType.both => CatalogStrings.typeBoth,
              }, style: tone(AppTextStyles.body)),
              // A radio-style dot: exactly one packaging is the default
              // (INV-01), and the dot reads as "one of these" where a
              // checkmark would not.
              isDefault: Semantics(
                label: packaging.isDefault
                    ? CatalogStrings.defaultPackaging
                    : null,
                child: Icon(
                  packaging.isDefault
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: packaging.isDefault
                      ? AppColors.focus
                      : AppColors.borderStrong,
                ),
              ),
              trailing: const Icon(
                Icons.chevron_right,
                color: AppColors.textMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
