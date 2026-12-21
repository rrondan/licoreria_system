import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/utils/money.dart';

/// A product's stock in a table. Negative stock is solid danger, as in the
/// catalog: it is information she must not miss (BR-23).
class StockFigure extends StatelessWidget {
  const StockFigure({required this.stock, super.key});

  final int stock;

  @override
  Widget build(BuildContext context) {
    final figure = Money.formatQuantity(stock);
    if (stock >= 0) return Text(figure, style: AppTextStyles.quantity);
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.stockEmpty,
        borderRadius: AppSpacing.borderRadiusSm,
      ),
      child: Padding(
        padding: AppSpacing.horizontalPaddingSm,
        child: Text(
          figure,
          style: AppTextStyles.quantity.copyWith(color: AppColors.onDanger),
        ),
      ),
    );
  }
}
