import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/presentation/bloc/sale_bloc.dart';
import 'package:licoreria_system/features/sales/presentation/widgets/molecules.dart';

/// The cart: a header and one [CartLineRow] per line, or, while empty, "Listo
/// para el siguiente cliente" (2026-12-10 redesign).
class CartTable extends StatelessWidget {
  const CartTable({
    required this.state,
    required this.onSelected,
    required this.onQuantityChanged,
    required this.onQuantityRequested,
    required this.onChilledToggled,
    required this.onExchangeRequested,
    required this.onRemoved,
    super.key,
  });

  final SaleReady state;
  final ValueChanged<int> onSelected;
  final void Function(int index, int quantity) onQuantityChanged;
  final ValueChanged<int> onQuantityRequested;
  final ValueChanged<int> onChilledToggled;
  final ValueChanged<int> onExchangeRequested;
  final ValueChanged<int> onRemoved;

  @override
  Widget build(BuildContext context) {
    final lines = state.cart.lines;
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
            const _Header(),
            Expanded(
              child: lines.isEmpty
                  ? const _Empty()
                  : ListView.builder(
                      itemCount: lines.length,
                      itemBuilder: (context, index) {
                        final line = lines[index];
                        return CartLineRow(
                          line: line,
                          isSelected: index == state.selectedLine,
                          isUnavailable: state.unavailableLines.contains(index),
                          stockWarning: state.exceedsStock(index)
                              ? state.stockOf(index)
                              : null,
                          onSelected: () => onSelected(index),
                          onIncreased: () =>
                              onQuantityChanged(index, line.quantity + 1),
                          onDecreased: () =>
                              onQuantityChanged(index, line.quantity - 1),
                          onQuantityRequested: () => onQuantityRequested(index),
                          onChilledToggled: () => onChilledToggled(index),
                          onExchangeRequested: () => onExchangeRequested(index),
                          onRemoved: () => onRemoved(index),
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

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: AppSpacing.columnHeaderHeight,
      padding: AppSpacing.horizontalPaddingLg,
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.divider)),
      ),
      child: const Row(
        children: [
          Expanded(
            child: Text(
              SalesStrings.columnProduct,
              style: AppTextStyles.columnHeader,
            ),
          ),
          SizedBox(
            width: AppSpacing.compactColumnWidth,
            child: Text(
              SalesStrings.columnQuantity,
              style: AppTextStyles.columnHeader,
              textAlign: TextAlign.center,
            ),
          ),
          SizedBox(
            width: AppSpacing.numericColumnWidth,
            child: Text(
              SalesStrings.columnPrice,
              style: AppTextStyles.columnHeader,
              textAlign: TextAlign.end,
            ),
          ),
          SizedBox(
            width: AppSpacing.numericColumnWidth,
            child: Text(
              SalesStrings.columnSubtotal,
              style: AppTextStyles.columnHeader,
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.sm,
        children: [
          Icon(
            Icons.qr_code_scanner,
            size: AppSpacing.xxl + AppSpacing.sm,
            color: AppColors.textSecondary,
          ),
          Text(SalesStrings.emptyCartTitle, style: AppTextStyles.cardTitle),
          Text(SalesStrings.emptyCartHelp, style: AppTextStyles.bodySecondary),
        ],
      ),
    );
  }
}
