import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/design_system/widgets/dialog_shortcuts.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';

/// "¿Descartar esta compra?" — asked before [lineCount] lines are lost.
/// True when she confirms.
Future<bool> showDiscardDialog(
  BuildContext context, {
  required int lineCount,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => DialogShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): () =>
              Navigator.of(context).pop(false),
        },
        child: AlertDialog(
          content: Text(
            lineCount == 1
                ? PurchasesStrings.discardQuestionOne
                : AppStrings.replace(PurchasesStrings.discardQuestion, {
                    'n': '$lineCount',
                  }),
            style: AppTextStyles.body,
          ),
          actionsPadding: AppSpacing.paddingLg,
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text(PurchasesStrings.discardBack),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text(PurchasesStrings.discardConfirm),
            ),
          ],
        ),
      ),
    ) ??
    false;
