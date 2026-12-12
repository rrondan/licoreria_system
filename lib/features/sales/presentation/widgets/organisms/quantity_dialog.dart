import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:licoreria_system/core/design_system/forms/text_limits.dart';
import 'package:licoreria_system/core/design_system/forms/validated_submit.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/widgets/dialog_shortcuts.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/presentation/forms/sales_field_validators.dart';

/// F3: type the quantity of the selected line. Returns it, or `null` if she
/// cancelled.
Future<int?> showQuantityDialog(BuildContext context, {required int current}) =>
    showDialog<int>(
      context: context,
      builder: (_) => _QuantityDialog(current: current),
    );

class _QuantityDialog extends StatefulWidget {
  const _QuantityDialog({required this.current});

  final int current;

  @override
  State<_QuantityDialog> createState() => _QuantityDialogState();
}

class _QuantityDialogState extends State<_QuantityDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _quantity = TextEditingController(text: '${widget.current}')
    ..selection = TextSelection(
      baseOffset: 0,
      extentOffset: '${widget.current}'.length,
    );

  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validateAndFocusFirstError()) return;
    Navigator.of(context).pop(int.parse(_quantity.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    return DialogShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.enter): _submit,
        const SingleActivator(LogicalKeyboardKey.numpadEnter): _submit,
      },
      child: AlertDialog(
        title: const Text(SalesStrings.quantityTitle),
        content: SizedBox(
          width: AppSpacing.formColumnWidth,
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteractionIfError,
            child: TextFormField(
              controller: _quantity,
              autofocus: true,
              inputFormatters: TextLimits.wholeNumber,
              decoration: const InputDecoration(
                labelText: SalesStrings.quantityLabel,
              ),
              validator: SalesFieldValidators.quantity,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(SalesStrings.cancel),
          ),
          FilledButton(
            onPressed: _submit,
            child: const Text(SalesStrings.accept),
          ),
        ],
      ),
    );
  }
}
