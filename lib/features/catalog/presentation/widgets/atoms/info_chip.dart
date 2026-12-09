import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';

/// A small labelled marker: `Envase`, `Inactivo`, `Sin código`.
///
/// An **atom** by composition rather than by length (ADR-0011 rule 1): it composes
/// no other in-house component. The reference project's 25-line limit is gone
/// because 14 of its 15 atoms broke it, which makes it noise rather than a rule.
///
/// Takes a resolved [Color] instead of a semantic name so that the caller decides
/// meaning and this stays a shape. All colours still come from `AppColors`.
///
/// Two looks. By default the label is [color] on a 10% tint of it, outlined:
/// the neutral marks (`Inactivo`, `Solo compra`). With [background] the chip is
/// **filled**: the label is [color] (the primary text colour if not given) on
/// [background], with no outline. That is how the Cusco design (ADR-0037) draws
/// every meaningful pill: chilled and returnable on their semantic surfaces,
/// "Por defecto" in solid ink, "Heredado" on corn. Every pair the catalog uses
/// is measured at AA in that ADR.
class InfoChip extends StatelessWidget {
  const InfoChip({
    required this.label,
    this.color,
    this.background,
    super.key,
  });

  final String label;
  final Color? color;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final fill = background;
    final resolved =
        color ?? (fill == null ? AppColors.textSecondary : AppColors.textPrimary);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxxs,
      ),
      decoration: BoxDecoration(
        color: fill ?? resolved.withValues(alpha: 0.10),
        borderRadius: AppSpacing.borderRadiusSm,
        border: fill == null
            ? Border.all(color: resolved.withValues(alpha: 0.35))
            : null,
      ),
      child: Text(label, style: AppTextStyles.badge.copyWith(color: resolved)),
    );
  }
}
