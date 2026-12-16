import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';

/// The product's name on a purchase line, under its column's name, as
/// `LineFigure` labels the figures. Start-aligned: it is text, not a figure.
class LineProductName extends StatelessWidget {
  const LineProductName({required this.name, super.key});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          PurchasesStrings.columnProduct,
          style: AppTextStyles.caption,
          maxLines: 1,
        ),
        AppSpacing.verticalXxs,
        Text(
          name,
          style: AppTextStyles.bodyStrong,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
