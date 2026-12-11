import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/features/sales/presentation/widgets/atoms.dart';

/// One line of the keyboard help: the key, and what it does.
class ShortcutRow extends StatelessWidget {
  const ShortcutRow({required this.keyLabel, required this.help, super.key});

  final String keyLabel;
  final String help;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
      child: Row(
        children: [
          KeyCap(keyLabel),
          AppSpacing.horizontalSm,
          Expanded(child: Text(help, style: AppTextStyles.bodySmall)),
        ],
      ),
    );
  }
}
