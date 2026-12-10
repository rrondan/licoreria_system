import 'package:flutter/material.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/forms/text_limits.dart';
import 'package:licoreria_system/core/design_system/forms/validated_submit.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/cash/constants/cash_strings.dart';
import 'package:licoreria_system/features/cash/domain/entities/open_cash_session.dart';
import 'package:licoreria_system/features/cash/presentation/forms/cash_field_validators.dart';
import 'package:licoreria_system/features/cash/presentation/widgets/atoms.dart';
import 'package:licoreria_system/features/cash/presentation/widgets/organisms/cash_summary.dart';

/// What she counted and her note.
typedef CashCountInput = ({int countedAmount, String? notes});

/// The close — F6: how the expected cash adds up, the one total she counted
/// (BR-78), the variance as she types, and an optional note (BR-72). An
/// invalid count is written under its field (ADR-0039). A count that does not
/// balance asks her to confirm before it is returned (BR-72).
///
/// A dialog over the cash screen, not a route (ADR-0013 rule 4): cancelling
/// leaves her exactly where she was.
Future<CashCountInput?> showCloseSessionDialog(
  BuildContext context, {
  required OpenCashSession session,
}) => showDialog<CashCountInput>(
  context: context,
  builder: (_) => _CloseSessionDialog(session: session),
);

class _CloseSessionDialog extends StatefulWidget {
  const _CloseSessionDialog({required this.session});

  final OpenCashSession session;

  @override
  State<_CloseSessionDialog> createState() => _CloseSessionDialogState();
}

class _CloseSessionDialogState extends State<_CloseSessionDialog> {
  final _formKey = GlobalKey<FormState>();
  final _counted = TextEditingController();
  final _notes = TextEditingController();

  /// Set when the count does not balance; the next press closes anyway
  /// (BR-72). A typo here would be stored as a shortfall, and a close cannot
  /// be undone, so she sees the difference once more before it is final.
  String? _varianceWarning;

  @override
  void dispose() {
    _counted.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _countEdited() => setState(() => _varianceWarning = null);

  void _submit() {
    if (!_formKey.currentState!.validateAndFocusFirstError()) return;
    final counted = Money.parse(_counted.text)!;
    final expected = widget.session.expectedAmount;
    final variance = counted - expected;
    if (variance != 0 && _varianceWarning == null) {
      setState(() {
        _varianceWarning = AppStrings.replace(
          variance < 0
              ? CashStrings.varianceShortWarning
              : CashStrings.varianceOverWarning,
          {
            'difference': Money.format(variance.abs()),
            'expected': Money.format(expected),
            'counted': Money.format(counted),
          },
        );
      });
      return;
    }
    final notes = _notes.text.trim();
    Navigator.of(context)
        .pop((countedAmount: counted, notes: notes.isEmpty ? null : notes));
  }

  @override
  Widget build(BuildContext context) {
    final counted = Money.parse(_counted.text);
    final variance = counted == null
        ? null
        : counted - widget.session.expectedAmount;
    return AlertDialog(
      title: const Text(CashStrings.closeTitle),
      content: SizedBox(
        width: AppSpacing.formColumnWidth,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteractionIfError,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CashSummary(session: widget.session),
                AppSpacing.verticalLg,
                const Text(
                  CashStrings.countedHelp,
                  style: AppTextStyles.bodySecondary,
                ),
                AppSpacing.verticalSm,
                AmountField(
                  controller: _counted,
                  label: CashStrings.countedLabel,
                  validator: CashFieldValidators.countedAmount,
                  autofocus: true,
                  // Rebuilds the variance as she types, and withdraws the
                  // warning: it was about the number she just changed.
                  onChanged: (_) => _countEdited(),
                ),
                if (variance != null) ...[
                  AppSpacing.verticalMd,
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          CashStrings.variance,
                          style: AppTextStyles.bodyStrong,
                        ),
                      ),
                      Text(
                        variance == 0
                            ? CashStrings.balanced
                            : Money.format(variance),
                        style: AppTextStyles.price.copyWith(
                          color: variance == 0
                              ? AppColors.success
                              : AppColors.danger,
                        ),
                      ),
                    ],
                  ),
                ],
                AppSpacing.verticalMd,
                TextFormField(
                  controller: _notes,
                  maxLength: TextLimits.reason,
                  buildCounter: TextLimits.counter,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: CashStrings.notesLabel,
                    hintText: CashStrings.notesHint,
                  ),
                ),
                // Not a field error: the count is valid and she may close.
                // Above the buttons, like BR-77's warning (ADR-0039 rule 7).
                if (_varianceWarning case final warning?) ...[
                  AppSpacing.verticalMd,
                  Text(warning, style: AppTextStyles.error),
                ],
              ],
            ),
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
            _varianceWarning == null
                ? CashStrings.closeSession
                : CashStrings.varianceConfirm,
          ),
        ),
      ],
    );
  }
}
