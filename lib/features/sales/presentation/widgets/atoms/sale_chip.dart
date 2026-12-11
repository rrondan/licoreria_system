import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';

/// A small mark in a row: "Helada +S/ 5.00", "Quedan 1 · se vende igual",
/// "Por defecto", "Cantidad: 2". Badge text on a tint, edged in its own
/// colour; the named constructors carry the redesign's pairs.
class SaleChip extends StatelessWidget {
  const SaleChip({
    required this.label,
    required this.foreground,
    required this.background,
    required this.edge,
    this.icon,
    super.key,
  });

  /// Chilled is always San Blas blue (ADR-0037).
  const SaleChip.chilled({required this.label, super.key})
    : foreground = AppColors.chilled,
      background = AppColors.chilledSurface,
      edge = AppColors.chilled,
      icon = Icons.ac_unit;

  /// BR-23, the stock under what the cart takes but still above zero.
  const SaleChip.warning({required this.label, super.key})
    : foreground = AppColors.stockLow,
      background = AppColors.warningSurface,
      edge = AppColors.stockLow,
      icon = null;

  /// BR-23, no stock or a negative one: information, never hidden.
  const SaleChip.danger({required this.label, super.key})
    : foreground = AppColors.stockEmpty,
      background = AppColors.dangerSurface,
      edge = AppColors.stockEmpty,
      icon = null;

  /// A returnable deposit line (BR-30): the returnable colours, as the cart
  /// shows them.
  const SaleChip.deposit({required this.label, super.key})
    : foreground = AppColors.returnable,
      background = AppColors.returnableSurface,
      edge = AppColors.returnable,
      icon = null;

  /// A neutral fact: "Por defecto".
  const SaleChip.neutral({required this.label, super.key})
    : foreground = AppColors.textSecondary,
      background = AppColors.surface,
      edge = AppColors.borderStrong,
      icon = null;

  /// The quantity typed before the code, inside the field.
  const SaleChip.quantity({required this.label, super.key})
    : foreground = AppColors.textPrimary,
      background = AppColors.n100,
      edge = AppColors.borderStrong,
      icon = null;

  final String label;
  final Color foreground;
  final Color background;
  final Color edge;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: AppSpacing.chipHeight,
      padding: AppSpacing.horizontalPaddingSm,
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppSpacing.borderRadiusSm,
        border: Border.all(color: edge),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon case final icon?) ...[
            Icon(icon, size: AppSpacing.md, color: foreground),
            AppSpacing.horizontalXxs,
          ],
          Text(label, style: AppTextStyles.badge.copyWith(color: foreground)),
        ],
      ),
    );
  }
}
