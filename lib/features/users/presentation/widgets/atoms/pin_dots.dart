import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';

/// How many digits of the PIN have been typed, as filled dots — never the digits
/// themselves (BR-111).
class PinDots extends StatelessWidget {
  const PinDots({required this.length, required this.filled, super.key});

  final int length;
  final int filled;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$filled / $length',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < length; i++) ...[
            if (i > 0) AppSpacing.horizontalMd,
            Container(
              width: AppSpacing.pinDotSize,
              height: AppSpacing.pinDotSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < filled ? AppColors.primary : AppColors.surface,
                border: Border.all(
                  color: i < filled
                      ? AppColors.primary
                      : AppColors.borderStrong,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
