import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/design_system/widgets/dialog_shortcuts.dart';

/// Asks [question] before something is lost. True when she confirms; [back],
/// Esc and a click outside all keep things as they were.
Future<bool> showQuestionDialog(
  BuildContext context, {
  required String question,
  required String back,
  required String confirm,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => DialogShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): () =>
              Navigator.of(context).pop(false),
        },
        child: AlertDialog(
          content: Text(question, style: AppTextStyles.body),
          actionsPadding: AppSpacing.paddingLg,
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(back),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(confirm),
            ),
          ],
        ),
      ),
    ) ??
    false;
