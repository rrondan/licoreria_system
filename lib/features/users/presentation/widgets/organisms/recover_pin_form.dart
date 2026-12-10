import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/presentation/widgets/atoms.dart';

/// The recovery code from paper, and a new PIN twice — BR-116.
class RecoverPinFormFields extends StatefulWidget {
  const RecoverPinFormFields({
    required this.isSaving,
    required this.onSubmitted,
    required this.onCancelled,
    this.errorMessage,
    super.key,
  });

  final bool isSaving;
  final String? errorMessage;
  final void Function(String recoveryCode, String newPin, String confirmation)
  onSubmitted;
  final VoidCallback onCancelled;

  @override
  State<RecoverPinFormFields> createState() => _RecoverPinFormState();
}

class _RecoverPinFormState extends State<RecoverPinFormFields> {
  final _code = TextEditingController();
  final _pin = TextEditingController();
  final _confirmation = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    _pin.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  void _submit() {
    if (widget.isSaving) return;
    widget.onSubmitted(_code.text, _pin.text, _confirmation.text);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RecoveryCodeField(
          controller: _code,
          autofocus: true,
          label: UsersStrings.recoveryCodeLabel,
          hint: UsersStrings.recoveryCodeHint,
        ),
        AppSpacing.verticalMd,
        PinField(controller: _pin, label: UsersStrings.newPinLabel),
        AppSpacing.verticalMd,
        PinField(
          controller: _confirmation,
          label: UsersStrings.pinConfirmationLabel,
          onSubmitted: (_) => _submit(),
        ),
        if (widget.errorMessage != null) ...[
          AppSpacing.verticalMd,
          Text(widget.errorMessage!, style: AppTextStyles.error),
        ],
        AppSpacing.verticalXl,
        Row(
          children: [
            TextButton(
              onPressed: widget.isSaving ? null : widget.onCancelled,
              child: const Text(UsersStrings.backToSignIn),
            ),
            const Spacer(),
            FilledButton(
              onPressed: widget.isSaving ? null : _submit,
              child: Text(
                widget.isSaving ? UsersStrings.saving : UsersStrings.recover,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
