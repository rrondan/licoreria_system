import 'package:flutter/material.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/forms/text_limits.dart';
import 'package:licoreria_system/core/design_system/forms/validated_submit.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/domain/usecases/user_input_rules.dart';
import 'package:licoreria_system/features/users/presentation/forms/user_field_validators.dart';
import 'package:licoreria_system/features/users/presentation/widgets/atoms.dart';

/// What the PIN dialog returns: the name when one was asked for, the new PIN,
/// and the current one when it was asked for (BR-118).
typedef PinFormResult = ({String name, String pin, String? currentPin});

/// Add an assistant, or change someone's PIN — a cancellable overlay over the
/// users list (ADR-0013 rule 4), not a route.
///
/// The PIN is asked twice and the two are compared here, because a typo is
/// something only the form can see. Its shape is checked with the use cases' own
/// rule, [UserInputRules.pin], so the length lives in one place (PR #5 review
/// S6), and the use case checks it again. Each error is written under its
/// field (ADR-0039). Returns `null` when cancelled.
///
/// With [asksCurrentPin] — an administrator's PIN — it asks for the PIN she has
/// now first (BR-118).
Future<PinFormResult?> showPinFormDialog(
  BuildContext context, {
  required String title,
  required bool asksName,
  bool asksCurrentPin = false,
  String? help,
}) {
  return showDialog<PinFormResult>(
    context: context,
    builder: (context) => _PinFormDialog(
      title: title,
      asksName: asksName,
      asksCurrentPin: asksCurrentPin,
      help: help,
    ),
  );
}

class _PinFormDialog extends StatefulWidget {
  const _PinFormDialog({
    required this.title,
    required this.asksName,
    required this.asksCurrentPin,
    required this.help,
  });

  final String title;
  final bool asksName;
  final bool asksCurrentPin;
  final String? help;

  @override
  State<_PinFormDialog> createState() => _PinFormDialogState();
}

class _PinFormDialogState extends State<_PinFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _currentPin = TextEditingController();
  final _pin = TextEditingController();
  final _confirmation = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _currentPin.dispose();
    _pin.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validateAndFocusFirstError()) return;
    Navigator.of(context).pop<PinFormResult>((
      name: _name.text.trim(),
      pin: _pin.text,
      currentPin: widget.asksCurrentPin ? _currentPin.text : null,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final help =
        widget.help ??
        (widget.asksCurrentPin ? UsersStrings.currentPinHelp : null);
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: AppSpacing.credentialPanelWidth,
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteractionIfError,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (help != null) ...[
                Text(help, style: AppTextStyles.bodySecondary),
                AppSpacing.verticalLg,
              ],
              if (widget.asksName) ...[
                TextFormField(
                  controller: _name,
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  maxLength: TextLimits.name,
                  buildCounter: TextLimits.counter,
                  decoration: const InputDecoration(
                    labelText: UsersStrings.nameLabel,
                  ),
                  validator: UserFieldValidators.name,
                ),
                AppSpacing.verticalMd,
              ],
              if (widget.asksCurrentPin) ...[
                PinField(
                  controller: _currentPin,
                  label: UsersStrings.currentPinLabel,
                  validator: UserFieldValidators.pin,
                  autofocus: true,
                ),
                AppSpacing.verticalMd,
              ],
              PinField(
                controller: _pin,
                label: widget.asksCurrentPin
                    ? UsersStrings.newPinLabel
                    : UsersStrings.pinLabel,
                validator: UserFieldValidators.pin,
                autofocus: !widget.asksName && !widget.asksCurrentPin,
              ),
              AppSpacing.verticalMd,
              PinField(
                controller: _confirmation,
                label: UsersStrings.pinConfirmationLabel,
                validator: UserFieldValidators.confirmationOf(() => _pin.text),
                onSubmitted: (_) => _save(),
              ),
            ],
          ),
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
