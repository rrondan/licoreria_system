import 'package:flutter/material.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/presentation/widgets/atoms/sale_chip.dart';

/// BR-23 on a line that takes more than the stock on hand: said in the line,
/// never a dialog, never a block.
///
/// Three faces (2026-12-10 redesign): some stock left is a warning ("Quedan 1
/// · se vende igual"); none, or a negative stock, is danger, and a negative
/// one asks for the inventory to be checked.
class StockWarning extends StatelessWidget {
  const StockWarning({required this.stock, super.key});

  /// The product's stock on hand, in base units.
  final int stock;

  @override
  Widget build(BuildContext context) {
    final count = Money.formatQuantity(stock.abs());
    if (stock > 0) {
      return SaleChip.warning(
        label: AppStrings.replace(SalesStrings.stockLeft, {'stock': count}),
      );
    }
    if (stock == 0) return const SaleChip.danger(label: SalesStrings.stockNone);
    return SaleChip.danger(
      label: AppStrings.replace(SalesStrings.stockNegative, {'stock': count}),
    );
  }
}
