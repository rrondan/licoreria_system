import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/forms/validated_submit.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/cash/constants/cash_strings.dart';
import 'package:licoreria_system/features/cash/presentation/forms/cash_field_validators.dart';
import 'package:licoreria_system/features/cash/presentation/widgets/atoms.dart';

/// Asks for the opening float (BR-70) and returns it in céntimos, or `null` if
/// she declined. The float is more than zero; its error is written under the
/// field (ADR-0039).
///
/// After a sign-in the way out reads "Ahora no" (BR-75): the catalog stays
/// usable without a session. From the cash screen it reads "Cancelar".
Future<int?> showOpenSessionDialog(
  BuildContext context, {
  required bool afterSignIn,
}) => showDialog<int>(
  context: context,
  builder: (_) => _OpenSessionDialog(afterSignIn: afterSignIn),
);

class _OpenSessionDialog extends StatefulWidget {
  const _OpenSessionDialog({required this.afterSignIn});

  final bool afterSignIn;

  @override
  State<_OpenSessionDialog> createState() => _OpenSessionDialogState();
}

class _OpenSessionDialogState extends State<_OpenSessionDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validateAndFocusFirstError()) return;
    Navigator.of(context).pop(Money.parse(_amount.text));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(CashStrings.openTitle),
      content: SizedBox(
        width: AppSpacing.formColumnWidth,
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteractionIfError,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                CashStrings.openHelp,
                style: AppTextStyles.bodySecondary,
              ),
              AppSpacing.verticalMd,
              AmountField(
                controller: _amount,
                label: CashStrings.openingFloatLabel,
                validator: CashFieldValidators.positiveAmount,
                autofocus: true,
                onSubmitted: (_) => _submit(),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            widget.afterSignIn ? CashStrings.notNow : CashStrings.cancel,
          ),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text(CashStrings.openSession),
        ),
      ],
    );
  }
}
