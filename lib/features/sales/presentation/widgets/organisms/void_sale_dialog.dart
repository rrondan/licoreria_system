import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/constants/payment_strings.dart';
import 'package:licoreria_system/core/design_system/forms/text_limits.dart';
import 'package:licoreria_system/core/design_system/forms/validated_submit.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/design_system/widgets/dialog_shortcuts.dart';
import 'package:licoreria_system/core/utils/cash_overdraw.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale.dart';

import 'package:licoreria_system/features/sales/presentation/forms/sales_field_validators.dart';

/// What she confirmed: the reason, and whether she accepted a cash refund
/// larger than the expected cash.
typedef VoidSaleInput = ({String reason, bool allowOverdraw});

/// Asks for the reason of a void (INV-13) and says what to give back, by each
/// way it was paid (decided 2026-12-11): the cash leaves the drawer; Yape,
/// Plin and card go back outside the system; what went on the tab comes off
/// the customer's debt (BR-24). A cash refund larger than [expectedCash] asks
/// her to confirm first, as a withdrawal does (BR-77).
///
/// [overdrawRefused]: the transaction refused it for BR-77 after she sent it,
/// because the drawer changed meanwhile. The dialog opens again with
/// [initialReason] and the warning already shown, so the next press confirms
/// (PR #11 review, suggestion 5).
Future<VoidSaleInput?> showVoidSaleDialog(
  BuildContext context, {
  required Sale sale,
  required int expectedCash,
  String initialReason = '',
  bool overdrawRefused = false,
}) => showDialog<VoidSaleInput>(
  context: context,
  builder: (_) => _VoidSaleDialog(
    sale: sale,
    expectedCash: expectedCash,
    initialReason: initialReason,
    overdrawRefused: overdrawRefused,
  ),
);

class _VoidSaleDialog extends StatefulWidget {
  const _VoidSaleDialog({
    required this.sale,
    required this.expectedCash,
    required this.initialReason,
    required this.overdrawRefused,
  });

  final Sale sale;
  final int expectedCash;
  final String initialReason;
  final bool overdrawRefused;

  @override
  State<_VoidSaleDialog> createState() => _VoidSaleDialogState();
}

class _VoidSaleDialogState extends State<_VoidSaleDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _reason = TextEditingController(text: widget.initialReason);

  /// Set when the cash refund is more than the expected cash; the next press
  /// confirms it.
  String? _overdrawWarning;

  @override
  void initState() {
    super.initState();
    if (widget.overdrawRefused) _overdrawWarning = _warning();
  }

  String _warning() => AppStrings.replace(SalesStrings.voidOverdrawWarning, {
    'expected': Money.format(widget.expectedCash),
    'amount': Money.format(widget.sale.cashPart),
  });

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validateAndFocusFirstError()) return;
    // A refusal from the transaction counts as an overdraw even if the
    // amount she was shown says otherwise: the drawer it read is the newer.
    final overdraws =
        widget.overdrawRefused ||
        CashOverdraw.exceeds(
          outgoing: widget.sale.cashPart,
          expected: widget.expectedCash,
        );
    if (overdraws && _overdrawWarning == null) {
      setState(() => _overdrawWarning = _warning());
      return;
    }
    Navigator.of(context)
        .pop((reason: _reason.text.trim(), allowOverdraw: overdraws));
  }

  @override
  Widget build(BuildContext context) {
    final sale = widget.sale;
    return DialogShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.enter): _submit,
        const SingleActivator(LogicalKeyboardKey.numpadEnter): _submit,
      },
      child: AlertDialog(
        title: Text(
          AppStrings.replace(SalesStrings.voidTitle, {
            'number': '${sale.receiptNumber}',
          }),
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
                const Text(
                  SalesStrings.voidHelp,
                  style: AppTextStyles.bodySecondary,
                ),
                AppSpacing.verticalMd,
                // All of it on the tab: there is nothing to give back.
                if (sale.cashPart > 0 || sale.paidOtherwise.isNotEmpty) ...[
                  const Text(
                    SalesStrings.refundTitle,
                    style: AppTextStyles.label,
                  ),
                  AppSpacing.verticalXxs,
                ],
                if (sale.cashPart > 0)
                  Text(
                    AppStrings.replace(SalesStrings.refundCash, {
                      'amount': Money.format(sale.cashPart),
                    }),
                    style: AppTextStyles.bodyStrong,
                  ),
                for (final payment in sale.paidOtherwise)
                  Text(
                    AppStrings.replace(SalesStrings.refundOther, {
                      'amount': Money.format(payment.amount),
                      'method': PaymentStrings.of(payment.method),
                    }),
                    style: AppTextStyles.bodyStrong,
                  ),
                if (sale.tabPart > 0) ...[
                  if (sale.tabPart < sale.total) AppSpacing.verticalMd,
                  const Text(SalesStrings.tabTitle, style: AppTextStyles.label),
                  AppSpacing.verticalXxs,
                  Text(
                    AppStrings.replace(SalesStrings.tabTakenBack, {
                      'amount': Money.format(sale.tabPart),
                      'name': sale.customerName ?? '',
                    }),
                    style: AppTextStyles.bodyStrong,
                  ),
                  const Text(
                    SalesStrings.tabTakenBackHelp,
                    style: AppTextStyles.bodySmall,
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
                    labelText: SalesStrings.voidReasonLabel,
                    hintText: SalesStrings.voidReasonHint,
                  ),
                  validator: SalesFieldValidators.voidReason,
                ),
                // Not a field error: she may go ahead. It sits above the
                // buttons, where the next press is.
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
            child: const Text(SalesStrings.cancel),
          ),
          FilledButton(
            onPressed: _submit,
            child: Text(
              _overdrawWarning == null
                  ? SalesStrings.voidAction
                  : SalesStrings.voidOverdrawConfirm,
            ),
          ),
        ],
      ),
    );
  }
}
