import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/forms/text_limits.dart';
import 'package:licoreria_system/core/design_system/forms/validated_submit.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/features/users/constants/users_strings.dart';
import 'package:licoreria_system/features/users/presentation/forms/user_field_validators.dart';
import 'package:licoreria_system/features/users/presentation/widgets/atoms.dart';

/// Name, PIN and the PIN again — the first administrator's form.
///
/// Each field's error is written under it (ADR-0039). [errorMessage] is what
/// the BLoC reports that belongs to no field (a failed save); it sits above
/// the button.
class CreateAdminFormFields extends StatefulWidget {
  const CreateAdminFormFields({
    required this.isSaving,
    required this.onSubmitted,
    this.errorMessage,
    super.key,
  });

  final bool isSaving;
  final String? errorMessage;
  final void Function(String name, String pin, String pinConfirmation)
  onSubmitted;

  @override
  State<CreateAdminFormFields> createState() => _CreateAdminFormState();
}

class _CreateAdminFormState extends State<CreateAdminFormFields> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _pin = TextEditingController();
  final _confirmation = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _pin.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  void _submit() {
    if (widget.isSaving) return;
    if (!_formKey.currentState!.validateAndFocusFirstError()) return;
    widget.onSubmitted(_name.text, _pin.text, _confirmation.text);
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteractionIfError,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _name,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            maxLength: TextLimits.name,
            buildCounter: TextLimits.counter,
            decoration: const InputDecoration(
              labelText: UsersStrings.nameLabel,
              hintText: UsersStrings.nameHint,
            ),
            validator: UserFieldValidators.name,
          ),
          AppSpacing.verticalMd,
          PinField(
            controller: _pin,
            label: UsersStrings.pinLabel,
            validator: UserFieldValidators.pin,
          ),
          AppSpacing.verticalMd,
          PinField(
            controller: _confirmation,
            label: UsersStrings.pinConfirmationLabel,
            validator: UserFieldValidators.confirmationOf(() => _pin.text),
            onSubmitted: (_) => _submit(),
          ),
          if (widget.errorMessage != null) ...[
            AppSpacing.verticalMd,
            Text(widget.errorMessage!, style: AppTextStyles.error),
          ],
          AppSpacing.verticalXl,
          FilledButton(
            onPressed: widget.isSaving ? null : _submit,
            child: Text(
              widget.isSaving
                  ? UsersStrings.saving
                  : UsersStrings.createAdminNext,
            ),
          ),
        ],
      ),
    );
  }
}
