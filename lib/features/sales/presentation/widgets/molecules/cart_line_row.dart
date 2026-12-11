import 'package:flutter/material.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart_line.dart';
import 'package:licoreria_system/features/sales/presentation/widgets/atoms.dart';
import 'package:licoreria_system/features/sales/presentation/widgets/molecules/line_key_bar.dart';
import 'package:licoreria_system/features/sales/presentation/widgets/molecules/returnable_line.dart';

/// One line of the cart (2026-12-10 redesign).
///
/// The selected line is outlined in San Blas with a bar at its left edge
/// (`selectionOutline`), on white: the old blue fill was the chilled chip's
/// own colour, so a chilled line lost its chip when selected. Under it, and
/// only under it, the [LineKeyBar]. A click anywhere on the row selects it.
class CartLineRow extends StatelessWidget {
  const CartLineRow({
    required this.line,
    required this.isSelected,
    required this.stockWarning,
    required this.onSelected,
    required this.onIncreased,
    required this.onDecreased,
    required this.onQuantityRequested,
    required this.onChilledToggled,
    required this.onExchangeRequested,
    required this.onRemoved,
    this.isUnavailable = false,
    super.key,
  });

  final CartLine line;
  final bool isSelected;

  /// The stock on hand when the cart takes more than it (BR-23), else `null`.
  final int? stockWarning;

  /// The packaging stopped being sold while in the cart (PR #10 review, B1).
  final bool isUnavailable;
  final VoidCallback onSelected;
  final VoidCallback onIncreased;
  final VoidCallback onDecreased;
  final VoidCallback onQuantityRequested;
  final VoidCallback onChilledToggled;
  final VoidCallback onExchangeRequested;
  final VoidCallback onRemoved;

  @override
  Widget build(BuildContext context) {
    final packaging = line.packaging;
    return ExcludeFocus(
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(bottom: BorderSide(color: AppColors.divider)),
        ),
        foregroundDecoration: isSelected
            ? const BoxDecoration(
                border: Border(
                  left: BorderSide(
                    color: AppColors.focus,
                    width: AppSpacing.selectionBarWidth,
                  ),
                  top: BorderSide(
                    color: AppColors.focus,
                    width: AppSpacing.selectionOutlineWidth,
                  ),
                  right: BorderSide(
                    color: AppColors.focus,
                    width: AppSpacing.selectionOutlineWidth,
                  ),
                  bottom: BorderSide(
                    color: AppColors.focus,
                    width: AppSpacing.selectionOutlineWidth,
                  ),
                ),
              )
            : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Material(
              color: AppColors.surface,
              child: InkWell(
                onTap: onSelected,
                canRequestFocus: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg + AppSpacing.xxs,
                    AppSpacing.xs + AppSpacing.xxs,
                    AppSpacing.lg,
                    AppSpacing.xs + AppSpacing.xxs,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _MainRow(
                        line: line,
                        stockWarning: stockWarning,
                        isUnavailable: isUnavailable,
                      ),
                      if (packaging.carriesReturnables) ...[
                        AppSpacing.verticalSm,
                        _Returnables(line: line),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            if (isSelected)
              LineKeyBar(
                isChilled: line.isChilled,
                offersChilled: packaging.offersChilled,
                carriesReturnables: packaging.carriesReturnables,
                onIncreased: onIncreased,
                onDecreased: onDecreased,
                onQuantityRequested: onQuantityRequested,
                onChilledToggled: onChilledToggled,
                onExchangeRequested: onExchangeRequested,
                onRemoved: onRemoved,
              ),
          ],
        ),
      ),
    );
  }
}

class _MainRow extends StatelessWidget {
  const _MainRow({
    required this.line,
    required this.stockWarning,
    required this.isUnavailable,
  });

  final CartLine line;
  final int? stockWarning;
  final bool isUnavailable;

  @override
  Widget build(BuildContext context) {
    final packaging = line.packaging;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSpacing.tableRowHeight),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  packaging.productName,
                  style: AppTextStyles.bodyStrong,
                  overflow: TextOverflow.ellipsis,
                ),
                AppSpacing.verticalXxs,
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xxs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      packaging.packagingName,
                      style: AppTextStyles.bodySecondary,
                    ),
                    // BR-16: shown only while chilled, with its surcharge.
                    if (line.appliedChilledSurcharge > 0)
                      SaleChip.chilled(
                        label: AppStrings.replace(SalesStrings.chilledBadge, {
                          'amount': Money.format(line.appliedChilledSurcharge),
                        }),
                      ),
                    if (stockWarning case final stock?)
                      StockWarning(stock: stock),
                    if (isUnavailable)
                      const SaleChip.danger(
                        label: SalesStrings.lineUnavailable,
                      ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(
            width: AppSpacing.compactColumnWidth,
            child: Text(
              Money.formatQuantity(line.quantity),
              style: AppTextStyles.priceLarge,
              textAlign: TextAlign.center,
            ),
          ),
          SizedBox(
            width: AppSpacing.numericColumnWidth,
            child: Text(
              Money.format(packaging.price + line.appliedChilledSurcharge),
              style: AppTextStyles.bodySecondary,
              textAlign: TextAlign.end,
            ),
          ),
          SizedBox(
            width: AppSpacing.numericColumnWidth,
            child: Text(
              Money.format(line.subtotal),
              style: AppTextStyles.price,
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}

/// The line's empties, one row per returnable type, on the returnable tint.
class _Returnables extends StatelessWidget {
  const _Returnables({required this.line});

  final CartLine line;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: const BoxDecoration(
        color: AppColors.returnableSurface,
        borderRadius: AppSpacing.borderRadiusMd,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xxs,
        children: [
          for (final deposit in line.packaging.deposits)
            ReturnableLine(
              name: deposit.returnableName,
              carried: line.carriedFor(deposit.returnableProductId),
              brought: line.exchangedFor(deposit.returnableProductId),
              deposit: deposit.deposit,
            ),
        ],
      ),
    );
  }
}
