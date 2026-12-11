import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/presentation/widgets/molecules.dart';

/// F1: every key of the sales screen. The row under the field names the
/// common ones; this is the rest (2026-12-10 redesign). Esc closes it.
Future<void> showKeyboardHelpDialog(BuildContext context) => showDialog<void>(
  context: context,
  builder: (_) => const _KeyboardHelpDialog(),
);

class _KeyboardHelpDialog extends StatelessWidget {
  const _KeyboardHelpDialog();

  static const List<(String, String)> _keys = [
    (SalesStrings.keyEnter, SalesStrings.helpEnter),
    (SalesStrings.keyQuantity, SalesStrings.helpQuantity),
    ('${SalesStrings.keyUp} ${SalesStrings.keyDown}', SalesStrings.helpArrows),
    (
      '${SalesStrings.keyPlus} ${SalesStrings.keyMinus}',
      SalesStrings.helpPlusMinus,
    ),
    (SalesStrings.keyF2, SalesStrings.helpF2),
    (SalesStrings.keyF3, SalesStrings.helpF3),
    (SalesStrings.keyF4, SalesStrings.helpF4),
    (SalesStrings.keyDelete, SalesStrings.helpDelete),
    (SalesStrings.keyEsc, SalesStrings.helpEsc),
    (SalesStrings.keyF12, SalesStrings.helpF12),
    (SalesStrings.keyF1, SalesStrings.helpF1),
  ];

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: SizedBox(
        width: AppSpacing.formColumnWidth,
        child: SingleChildScrollView(
          padding: AppSpacing.paddingXl,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                SalesStrings.keyboardTitle,
                style: AppTextStyles.sectionTitle,
              ),
              AppSpacing.verticalMd,
              for (final (key, help) in _keys)
                ShortcutRow(keyLabel: key, help: help),
            ],
          ),
        ),
      ),
    );
  }
}
