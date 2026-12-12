import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/constants/payment_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/design_system/widgets/amount_field.dart';
import 'package:licoreria_system/core/design_system/widgets/choice_button.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/customers/constants/customers_strings.dart';
import 'package:licoreria_system/features/customers/domain/entities/customer.dart';
import 'package:licoreria_system/features/customers/presentation/forms/customer_field_validators.dart';
import 'package:licoreria_system/features/customers/presentation/widgets/organisms/submit_dialog.dart';

/// Takes what [customer] pays of their tab — BR-83: how much, never more than
/// they owe, and how.
Future<void> showTabPaymentDialog(
  BuildContext context, {
  required Customer customer,
  required Future<SubmitRefusal?> Function({
    required int amount,
    required PaymentMethod method,
  })
  onSubmit,
}) => showDialog(
  context: context,
  barrierDismissible: false,
  builder: (_) => _TabPaymentDialog(customer: customer, onSubmit: onSubmit),
);

class _TabPaymentDialog extends StatefulWidget {
  const _TabPaymentDialog({required this.customer, required this.onSubmit});

  final Customer customer;
  final Future<SubmitRefusal?> Function({
    required int amount,
    required PaymentMethod method,
  })
  onSubmit;

  @override
  State<_TabPaymentDialog> createState() => _TabPaymentDialogState();
}

class _TabPaymentDialogState extends State<_TabPaymentDialog> {
  final _amount = TextEditingController();
  PaymentMethod _method = PaymentMethod.cash;

  int get _owed => widget.customer.tabBalance;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SubmitDialog(
      title: AppStrings.replace(CustomersStrings.paymentTitle, {
        'name': widget.customer.name,
      }),
      confirmLabel: CustomersStrings.paymentConfirm,
      onSubmit: ({required confirmed}) =>
          widget.onSubmit(amount: Money.parse(_amount.text)!, method: _method),
      children: [
        Text(
          AppStrings.replace(CustomersStrings.paymentOwes, {
            'amount': Money.format(_owed),
          }),
          style: AppTextStyles.bodyStrong,
        ),
        AppSpacing.verticalMd,
        AmountField(
          controller: _amount,
          label: CustomersStrings.amountLabel,
          autofocus: true,
          validator: (text) =>
              CustomerFieldValidators.payment(text, owed: _owed),
        ),
        AppSpacing.verticalXs,
        // The dialog's Enter records the payment. On one of these it has to
        // press them: otherwise a payment she meant as Yape is kept as cash.
        Shortcuts(
          shortcuts: const {
            SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
            SingleActivator(LogicalKeyboardKey.numpadEnter): ActivateIntent(),
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextButton(
                onPressed: () => _amount.text = Money.formatForInput(_owed),
                child: Text(
                  AppStrings.replace(CustomersStrings.payAll, {
                    'amount': Money.format(_owed),
                  }),
                ),
              ),
              AppSpacing.verticalSm,
              const Text(
                CustomersStrings.methodLabel,
                style: AppTextStyles.label,
              ),
              AppSpacing.verticalXs,
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final method in PaymentMethod.settling)
                    ChoiceButton(
                      label: PaymentStrings.of(method),
                      isSelected: method == _method,
                      onPressed: () => setState(() => _method = method),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
