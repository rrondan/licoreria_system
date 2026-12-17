import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';

/// A figure of a purchase line she does not type — the units, the cost per
/// unit, the subtotal — under its name. Empty until it can be computed.
class LineFigure extends StatelessWidget {
  const LineFigure({required this.label, required this.value, super.key});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: AppTextStyles.caption, maxLines: 1),
        AppSpacing.verticalXxs,
        Text(value ?? '', style: AppTextStyles.price),
      ],
    );
  }
}
