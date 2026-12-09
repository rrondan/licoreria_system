import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product_with_packagings.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/atoms.dart';

/// The catalog as a dense table: one 40 px row per product, twelve on a
/// 1366×768 screen (ADR-0038). The packagings, which made each product a tall
/// card before, live in the detail pane beside it.
///
/// A click selects; a double click opens the editor. The keyboard path is the
/// search field's (↑ ↓ to choose, Enter on an empty field to edit), so this
/// widget never takes focus away from where the scanner types.
///
/// Rows are a fixed height, which lets the table scroll the selected row into
/// view by arithmetic rather than by measuring — ↑ ↓ past the edge of the
/// visible rows must not leave the selection off-screen.
class CatalogTable extends StatefulWidget {
  const CatalogTable({
    required this.entries,
    required this.selectedProductId,
    required this.categoryNameOf,
    required this.emptyMessage,
    required this.onSelected,
    required this.onOpened,
    super.key,
  });

  final List<ProductWithPackagings> entries;
  final String? selectedProductId;
  final String Function(String categoryId) categoryNameOf;
  final String emptyMessage;
  final ValueChanged<String> onSelected;
  final ValueChanged<String> onOpened;

  @override
  State<CatalogTable> createState() => _CatalogTableState();
}

class _CatalogTableState extends State<CatalogTable> {
  final ScrollController _scroll = ScrollController();

  @override
  void didUpdateWidget(CatalogTable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedProductId != widget.selectedProductId) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
    }
  }

  void _reveal() {
    if (!_scroll.hasClients) return;
    final index = widget.entries.indexWhere(
      (entry) => entry.product.id == widget.selectedProductId,
    );
    if (index < 0) return;
    const row = AppSpacing.tableRowHeight;
    final top = index * row;
    final position = _scroll.position;
    final viewport = position.viewportDimension;
    if (top < position.pixels) {
      _scroll.jumpTo(top);
    } else if (top + row > position.pixels + viewport) {
      _scroll.jumpTo(top + row - viewport);
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectedId =
        widget.selectedProductId ?? widget.entries.firstOrNull?.product.id;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.borderRadiusLg,
        border: Border.all(color: AppColors.border),
      ),
      child: ClipRRect(
        borderRadius: AppSpacing.borderRadiusLg,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _HeaderRow(),
            const Divider(),
            Expanded(
              child: widget.entries.isEmpty
                  ? Center(
                      child: Padding(
                        padding: AppSpacing.paddingXl,
                        child: Text(
                          widget.emptyMessage,
                          style: AppTextStyles.bodySecondary,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : ListView.separated(
                      controller: _scroll,
                      itemCount: widget.entries.length,
                      separatorBuilder: (_, _) => const Divider(),
                      itemBuilder: (context, index) {
                        final entry = widget.entries[index];
                        final id = entry.product.id;
                        return _ProductRow(
                          key: ValueKey(id),
                          entry: entry,
                          categoryName: widget.categoryNameOf(
                            entry.product.categoryId,
                          ),
                          isSelected: id == selectedId,
                          onTap: () => widget.onSelected(id),
                          onDoubleTap: () => widget.onOpened(id),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The column layout, shared by the header and every row so they cannot drift
/// apart: name and attributes flex, the figures are fixed and right-aligned.
class _Columns extends StatelessWidget {
  const _Columns({
    required this.product,
    required this.category,
    required this.stock,
    required this.status,
    required this.price,
    required this.attributes,
  });

  final Widget product;
  final Widget category;
  final Widget stock;
  final Widget status;
  final Widget price;
  final Widget attributes;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          flex: 5,
          child: Padding(padding: AppSpacing.cellPadding, child: product),
        ),
        Expanded(
          flex: 2,
          child: Padding(padding: AppSpacing.cellPadding, child: category),
        ),
        SizedBox(
          width: AppSpacing.numericColumnWidth,
          child: Padding(
            padding: AppSpacing.cellPadding,
            child: Align(alignment: Alignment.centerRight, child: stock),
          ),
        ),
        SizedBox(
          width: AppSpacing.statusColumnWidth,
          child: Padding(
            padding: AppSpacing.cellPadding,
            child: Align(alignment: Alignment.centerLeft, child: status),
          ),
        ),
        SizedBox(
          width: AppSpacing.numericColumnWidth,
          child: Padding(
            padding: AppSpacing.cellPadding,
            child: Align(alignment: Alignment.centerRight, child: price),
          ),
        ),
        Expanded(
          flex: 3,
          child: Padding(padding: AppSpacing.cellPadding, child: attributes),
        ),
      ],
    );
  }
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: AppSpacing.verticalPaddingSm,
      child: _Columns(
        product: Text(
          CatalogStrings.columnProduct,
          style: AppTextStyles.columnHeader,
        ),
        category: Text(
          CatalogStrings.columnCategory,
          style: AppTextStyles.columnHeader,
        ),
        stock: Text(
          CatalogStrings.columnStock,
          style: AppTextStyles.columnHeader,
        ),
        status: Text(
          CatalogStrings.columnStatus,
          style: AppTextStyles.columnHeader,
        ),
        price: Text(
          CatalogStrings.columnUnitPrice,
          style: AppTextStyles.columnHeader,
        ),
        attributes: Text(
          CatalogStrings.columnAttributes,
          style: AppTextStyles.columnHeader,
        ),
      ),
    );
  }
}

class _ProductRow extends StatelessWidget {
  const _ProductRow({
    required this.entry,
    required this.categoryName,
    required this.isSelected,
    required this.onTap,
    required this.onDoubleTap,
    super.key,
  });

  final ProductWithPackagings entry;
  final String categoryName;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onDoubleTap;

  @override
  Widget build(BuildContext context) {
    final product = entry.product;
    // "Precio und" is the factor-1 packaging's price: the unit price, whatever
    // the default packaging happens to be.
    final unitPrice = entry.packagings
        .where((packaging) => packaging.factor == 1)
        .firstOrNull
        ?.price;

    return Semantics(
      selected: isSelected,
      onTap: onTap,
      // Selecting happens on the raw press, outside the gesture arena. With a
      // double click also listening, a tap recogniser would hold every single
      // click for the double-click timeout before selecting — a lag she would
      // feel on every row.
      child: Listener(
        onPointerDown: (_) => onTap(),
        child: Material(
          color: isSelected ? AppColors.selectedSurface : AppColors.surface,
          child: InkWell(
            onDoubleTap: onDoubleTap,
            hoverColor: AppColors.hoverOverlay,
            child: Container(
              height: AppSpacing.tableRowHeight,
              // The selected row's left edge is a focus-blue bar: where she is,
              // in the colour that always means "where you are" (ADR-0037).
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(
                    color: isSelected ? AppColors.focus : Colors.transparent,
                    width: AppSpacing.xxxs,
                  ),
                ),
              ),
              child: _Columns(
                product: Text(
                  product.name,
                  style: AppTextStyles.bodyStrong,
                  overflow: TextOverflow.ellipsis,
                ),
                category: Text(
                  categoryName,
                  style: AppTextStyles.bodySecondary,
                  overflow: TextOverflow.ellipsis,
                ),
                stock: Text(
                  Money.formatQuantity(product.currentStock),
                  style: AppTextStyles.quantity,
                ),
                status: StockBadge(
                  currentStock: product.currentStock,
                  reorderLevel: product.reorderLevel,
                ),
                price: Text(
                  unitPrice == null
                      ? CatalogStrings.noPrice
                      : Money.format(unitPrice),
                  style: unitPrice == null
                      ? AppTextStyles.caption
                      : AppTextStyles.price,
                ),
                attributes: _Attributes(entry: entry),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Attributes extends StatelessWidget {
  const _Attributes({required this.entry});

  final ProductWithPackagings entry;

  @override
  Widget build(BuildContext context) {
    final product = entry.product;
    return ClipRect(
      child: Wrap(
        spacing: AppSpacing.xs,
        clipBehavior: Clip.hardEdge,
        children: [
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
      ),
    );
  }
}
