import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/features/sales/presentation/widgets/atoms.dart';

/// One or more keys and what they do, inline: "[↑][↓] elige línea". With
/// [onTap] the mouse can press it too, which is how the bar under the
/// selected line replaces the row's own buttons (2026-12-10 redesign).
class KeyHint extends StatelessWidget {
  const KeyHint({
    required this.keys,
    this.label,
    this.onTap,
    this.style = AppTextStyles.caption,
    super.key,
  });

  final List<String> keys;

  /// What the keys do; null for a key that says it by itself, like "+".
  final String? label;
  final VoidCallback? onTap;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final key in keys) ...[KeyCap(key), AppSpacing.horizontalXxs],
        if (label case final label?) ...[
          AppSpacing.horizontalXxs,
          Flexible(child: Text(label, style: style)),
        ],
      ],
    );
    final tap = onTap;
    if (tap == null) return content;
    // Out of the Tab order: the keys are the keyboard's way, and the scan
    // field keeps the focus.
    return ExcludeFocus(
      child: InkWell(
        onTap: tap,
        borderRadius: AppSpacing.borderRadiusSm,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
          child: content,
        ),
      ),
    );
  }
}
