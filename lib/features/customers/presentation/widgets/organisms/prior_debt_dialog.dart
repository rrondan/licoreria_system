import 'package:flutter/material.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/forms/text_limits.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/design_system/widgets/amount_field.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/customers/constants/customers_strings.dart';
import 'package:licoreria_system/features/customers/domain/entities/customer.dart';
import 'package:licoreria_system/features/customers/presentation/forms/customer_field_validators.dart';
import 'package:licoreria_system/features/customers/presentation/widgets/organisms/submit_dialog.dart';

/// Records what [customer] owed before the system, and where it comes from —
/// BR-84.
Future<void> showPriorDebtDialog(
  BuildContext context, {
  required Customer customer,
  required Future<SubmitRefusal?> Function({
    required int amount,
    required String notes,
  })
  onSubmit,
}) => showDialog(
  context: context,
  barrierDismissible: false,
  builder: (_) => _PriorDebtDialog(customer: customer, onSubmit: onSubmit),
);

class _PriorDebtDialog extends StatefulWidget {
  const _PriorDebtDialog({required this.customer, required this.onSubmit});

  final Customer customer;
  final Future<SubmitRefusal?> Function({
    required int amount,
    required String notes,
  })
  onSubmit;

  @override
  State<_PriorDebtDialog> createState() => _PriorDebtDialogState();
}

class _PriorDebtDialogState extends State<_PriorDebtDialog> {
  final _amount = TextEditingController();
  final _notes = TextEditingController();

  @override
  void dispose() {
    _amount.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SubmitDialog(
      title: AppStrings.replace(CustomersStrings.priorDebtTitle, {
        'name': widget.customer.name,
      }),
      confirmLabel: CustomersStrings.save,
      onSubmit: ({required confirmed}) => widget.onSubmit(
        amount: Money.parse(_amount.text)!,
        notes: _notes.text.trim(),
      ),
      children: [
        const Text(
          CustomersStrings.priorDebtHelp,
          style: AppTextStyles.bodySecondary,
        ),
        AppSpacing.verticalMd,
        AmountField(
          controller: _amount,
          label: CustomersStrings.amountLabel,
          autofocus: true,
          validator: CustomerFieldValidators.amount,
        ),
        AppSpacing.verticalMd,
        TextFormField(
          controller: _notes,
          maxLength: TextLimits.reason,
          buildCounter: TextLimits.counter,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: CustomersStrings.priorDebtNoteLabel,
            hintText: CustomersStrings.priorDebtNoteHint,
          ),
          validator: CustomerFieldValidators.note,
        ),
      ],
    );
  }
}
