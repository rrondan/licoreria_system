import 'package:flutter/material.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/presentation/widgets/atoms.dart';

/// What the PIN dialog returns: the name when one was asked for, and the PIN.
typedef PinFormResult = ({String name, String pin});

/// Add an assistant, or change someone's PIN — a cancellable overlay over the
/// users list (ADR-0013 rule 4), not a route.
///
/// The PIN is asked twice and the two are compared here, because a typo is
/// something only the form can see. Shape and name are checked again by the use
/// case. Returns `null` when cancelled.
Future<PinFormResult?> showPinFormDialog(
  BuildContext context, {
  required String title,
  required bool asksName,
  String? help,
}) {
  return showDialog<PinFormResult>(
    context: context,
    builder: (context) =>
        _PinFormDialog(title: title, asksName: asksName, help: help),
  );
}

class _PinFormDialog extends StatefulWidget {
  const _PinFormDialog({
    required this.title,
    required this.asksName,
    required this.help,
  });

  final String title;
  final bool asksName;
  final String? help;

  @override
  State<_PinFormDialog> createState() => _PinFormDialogState();
}

class _PinFormDialogState extends State<_PinFormDialog> {
  final _name = TextEditingController();
  final _pin = TextEditingController();
  final _confirmation = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _pin.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  void _save() {
    if (widget.asksName && _name.text.trim().isEmpty) {
      setState(() => _error = UsersStrings.validationNameRequired);
      return;
    }
    if (_pin.text.length != 4) {
      setState(() => _error = UsersStrings.validationPinFormat);
      return;
    }
    if (_pin.text != _confirmation.text) {
      setState(() => _error = UsersStrings.validationPinMismatch);
      return;
    }
    Navigator.of(context)
        .pop<PinFormResult>((name: _name.text.trim(), pin: _pin.text));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: AppSpacing.credentialPanelWidth,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.help != null) ...[
              Text(widget.help!, style: AppTextStyles.bodySecondary),
              AppSpacing.verticalLg,
            ],
            if (widget.asksName) ...[
              TextField(
                controller: _name,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: UsersStrings.nameLabel,
                ),
              ),
              AppSpacing.verticalMd,
            ],
            PinField(
              controller: _pin,
              label: UsersStrings.pinLabel,
              autofocus: !widget.asksName,
            ),
            AppSpacing.verticalMd,
            PinField(
              controller: _confirmation,
              label: UsersStrings.pinConfirmationLabel,
              onSubmitted: (_) => _save(),
            ),
            if (_error != null) ...[
              AppSpacing.verticalMd,
              Text(_error!, style: AppTextStyles.error),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(onPressed: _save, child: const Text(UsersStrings.save)),
      ],
    );
  }
}
