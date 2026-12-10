import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';

/// One key of the PIN pad: a digit, or the delete key with an icon.
class PinKey extends StatelessWidget {
  const PinKey({
    required this.onPressed,
    this.digit,
    this.icon,
    this.semanticLabel,
    super.key,
  }) : assert(digit != null || icon != null, 'A key shows a digit or an icon');

  final String? digit;
  final IconData? icon;
  final String? semanticLabel;

  /// `null` disables the key — while a PIN is being checked.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: AppSpacing.pinKeySize,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          shape: const CircleBorder(),
          padding: EdgeInsets.zero,
        ),
        child: digit != null
            ? Text(digit!, style: AppTextStyles.pinKey)
            : Icon(icon, semanticLabel: semanticLabel),
      ),
    );
  }
}
