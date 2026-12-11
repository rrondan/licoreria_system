import 'package:flutter/material.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/forms/text_limits.dart';
import 'package:licoreria_system/core/design_system/forms/validated_submit.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/utils/cash_overdraw.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/cash/constants/cash_strings.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement_type.dart';
import 'package:licoreria_system/features/cash/presentation/forms/cash_field_validators.dart';
import 'package:licoreria_system/features/cash/presentation/widgets/atoms.dart';

/// What she typed for a withdrawal or a cash deposit. [amount] is positive
/// céntimos; [allowOverdraw] says she confirmed a withdrawal larger than the
/// expected cash (BR-77).
typedef CashMovementInput = ({int amount, String reason, bool allowOverdraw});

/// Asks for the amount and the reason of a withdrawal or a cash deposit
/// (BR-73). A withdrawal larger than [expectedAmount] asks her to confirm
/// before it is returned (BR-77).
Future<CashMovementInput?> showCashMovementDialog(
  BuildContext context, {
  required CashMovementType type,
  required int expectedAmount,
}) => showDialog<CashMovementInput>(
  context: context,
  builder: (_) =>
      _CashMovementDialog(type: type, expectedAmount: expectedAmount),
);

class _CashMovementDialog extends StatefulWidget {
  const _CashMovementDialog({required this.type, required this.expectedAmount});

  final CashMovementType type;
  final int expectedAmount;

  @override
  State<_CashMovementDialog> createState() => _CashMovementDialogState();
}

class _CashMovementDialogState extends State<_CashMovementDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _reason = TextEditingController();

  /// Set when the withdrawal is larger than the expected cash; the next press
  /// confirms it (BR-77).
  String? _overdrawWarning;

  bool get _isWithdrawal => widget.type == CashMovementType.withdrawal;

  @override
  void dispose() {
    _amount.dispose();
    _reason.dispose();
    super.dispose();
  }

  void _edited() {
    if (_overdrawWarning != null) setState(() => _overdrawWarning = null);
  }

  void _submit() {
    // ADR-0039: both fields are checked at once, each error under its field.
    if (!_formKey.currentState!.validateAndFocusFirstError()) return;
    final amount = Money.parse(_amount.text)!;
    final reason = _reason.text.trim();
    final overdraws =
        _isWithdrawal &&
        CashOverdraw.exceeds(outgoing: amount, expected: widget.expectedAmount);
    if (overdraws && _overdrawWarning == null) {
      setState(() {
        _overdrawWarning = AppStrings.replace(CashStrings.overdrawWarning, {
          'expected': Money.format(widget.expectedAmount),
          'amount': Money.format(amount),
        });
      });
      return;
    }
    Navigator.of(context)
        .pop((amount: amount, reason: reason, allowOverdraw: overdraws));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        _isWithdrawal ? CashStrings.withdrawalTitle : CashStrings.depositTitle,
      ),
      content: SizedBox(
        width: AppSpacing.formColumnWidth,
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteractionIfError,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AmountField(
                controller: _amount,
                label: CashStrings.amountLabel,
                validator: CashFieldValidators.positiveAmount,
                autofocus: true,
                onChanged: (_) => _edited(),
              ),
              AppSpacing.verticalMd,
              TextFormField(
                controller: _reason,
                maxLength: TextLimits.reason,
                buildCounter: TextLimits.counter,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: CashStrings.reasonLabel,
                  hintText: _isWithdrawal
                      ? CashStrings.withdrawalReasonHint
                      : CashStrings.depositReasonHint,
                ),
                validator: CashFieldValidators.reason,
                onFieldSubmitted: (_) => _submit(),
              ),
              // BR-77 is not a field error: the amount is valid, and she may
              // go ahead. It sits above the buttons, where the next press is.
              if (_overdrawWarning case final warning?) ...[
                AppSpacing.verticalMd,
                Text(warning, style: AppTextStyles.error),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(CashStrings.cancel),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(
            _overdrawWarning == null
                ? CashStrings.save
                : CashStrings.overdrawConfirm,
          ),
        ),
      ],
    );
  }
}
