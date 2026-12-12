import 'package:flutter/material.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/constants/payment_strings.dart';
import 'package:licoreria_system/core/design_system/forms/text_limits.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/customers/constants/customers_strings.dart';
import 'package:licoreria_system/features/customers/domain/entities/customer.dart';
import 'package:licoreria_system/features/customers/domain/entities/tab_movement.dart';
import 'package:licoreria_system/features/customers/presentation/forms/customer_field_validators.dart';
import 'package:licoreria_system/features/customers/presentation/forms/customer_labels.dart';
import 'package:licoreria_system/features/customers/presentation/widgets/organisms/submit_dialog.dart';

/// Voids a payment (BR-83) or what was owed before (BR-84): what it does to
/// the debt, what she gives back, and why.
///
/// When the drawer should not hold the cash it gives back, the answer says so
/// and the next press goes ahead (BR-77).
Future<void> showVoidTabMovementDialog(
  BuildContext context, {
  required Customer customer,
  required TabMovement movement,
  required Future<SubmitRefusal?> Function({
    required String reason,
    required bool allowOverdraw,
  })
  onSubmit,
}) => showDialog(
  context: context,
  barrierDismissible: false,
  builder: (_) => _VoidTabMovementDialog(
    customer: customer,
    movement: movement,
    onSubmit: onSubmit,
  ),
);

class _VoidTabMovementDialog extends StatefulWidget {
  const _VoidTabMovementDialog({
    required this.customer,
    required this.movement,
    required this.onSubmit,
  });

  final Customer customer;
  final TabMovement movement;
  final Future<SubmitRefusal?> Function({
    required String reason,
    required bool allowOverdraw,
  })
  onSubmit;

  @override
  State<_VoidTabMovementDialog> createState() => _VoidTabMovementDialogState();
}

class _VoidTabMovementDialogState extends State<_VoidTabMovementDialog> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final movement = widget.movement;
    final values = {'amount': Money.format(movement.amount)};
    return SubmitDialog(
      title: movement.isPayment
          ? CustomersStrings.voidPaymentTitle
          : CustomersStrings.voidPriorDebtTitle,
      confirmLabel: CustomersStrings.voidAction,
      onSubmit: ({required confirmed}) => widget.onSubmit(
        reason: _reason.text.trim(),
        allowOverdraw: confirmed,
      ),
      children: [
        Text(
          movement.isPayment
              ? CustomersStrings.voidPaymentHelp
              : CustomersStrings.voidPriorDebtHelp,
          style: AppTextStyles.bodySecondary,
        ),
        AppSpacing.verticalMd,
        Text(
          CustomerLabels.afterVoid(widget.customer, movement),
          style: AppTextStyles.bodyStrong,
        ),
        if (movement.method case final method?) ...[
          AppSpacing.verticalXxs,
          Text(
            method == PaymentMethod.cash
                ? AppStrings.replace(CustomersStrings.voidPaymentCash, values)
                : AppStrings.replace(CustomersStrings.voidPaymentOther, {
                    ...values,
                    'method': PaymentStrings.of(method),
                  }),
            style: AppTextStyles.bodyStrong,
          ),
        ],
        AppSpacing.verticalMd,
        TextFormField(
          controller: _reason,
          autofocus: true,
          maxLength: TextLimits.reason,
          buildCounter: TextLimits.counter,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: CustomersStrings.reasonLabel,
            hintText: CustomersStrings.reasonHint,
          ),
          validator: CustomerFieldValidators.reason,
        ),
      ],
    );
  }
}
