import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/presentation/widgets/atoms.dart';

/// The foot of a sales dialog (2026-12-10 redesign): going back on the left,
/// outlined with its Esc; confirming in teja across the rest, with its Enter.
/// [onConfirm] `null` turns confirming off, and the dialog says why.
class DialogActions extends StatelessWidget {
  const DialogActions({
    required this.backLabel,
    required this.confirmLabel,
    required this.onBack,
    required this.onConfirm,
    super.key,
  });

  final String backLabel;
  final String confirmLabel;
  final VoidCallback onBack;
  final VoidCallback? onConfirm;

  @override
  Widget build(BuildContext context) {
    final enabled = onConfirm != null;
    return Row(
      spacing: AppSpacing.md,
      children: [
        // A dialog may listen for Enter everywhere to confirm. With the
        // keyboard on this button, Enter goes back: it used to charge the
        // sale (found driving the app, 2026-12-11).
        CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.enter): onBack,
            const SingleActivator(LogicalKeyboardKey.numpadEnter): onBack,
          },
          child: OutlinedButton(
            onPressed: onBack,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, AppSpacing.xxxl),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.sm,
              children: [Text(backLabel), const KeyCap(SalesStrings.keyEsc)],
            ),
          ),
        ),
        Expanded(
          child: FilledButton(
            onPressed: onConfirm,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(AppSpacing.xxxl),
              disabledForegroundColor: AppColors.textSecondary,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: AppSpacing.sm,
              children: [
                Text(confirmLabel),
                KeyCap(SalesStrings.keyEnter, onPrimary: enabled),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
