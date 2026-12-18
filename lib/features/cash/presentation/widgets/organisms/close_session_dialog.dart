import 'package:flutter/material.dart';
import 'package:licoreria_system/core/boleta/boleta.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/forms/text_limits.dart';
import 'package:licoreria_system/core/design_system/forms/validated_submit.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/design_system/widgets/amount_field.dart';
import 'package:licoreria_system/core/design_system/widgets/boleta_fields.dart';
import 'package:licoreria_system/core/design_system/widgets/close_own_dialog.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/cash/constants/cash_strings.dart';
import 'package:licoreria_system/features/cash/domain/entities/open_cash_session.dart';
import 'package:licoreria_system/features/cash/presentation/forms/cash_field_validators.dart';
import 'package:licoreria_system/features/cash/presentation/widgets/molecules.dart';
import 'package:licoreria_system/features/cash/presentation/widgets/organisms/cash_summary.dart';

/// What she counted, her note, and the day's consolidated Boleta if she
/// filled it in (BR-43).
typedef CashCountInput = ({
  int countedAmount,
  String? notes,
  Boleta? consolidatedBoleta,
});

/// The close — F6: how the expected cash adds up, the one total she counted
/// (BR-78), the variance as she types, and an optional note (BR-72). An
/// invalid count is written under its field (ADR-0039). A count that does not
/// balance asks her to confirm before it is returned (BR-72).
///
/// With sales that have no Boleta, it shows them and takes the day's
/// consolidated one (BR-43): she says she filled it in, and only then are its
/// fields shown. Closing without it is allowed. They go beside the count, not
/// under it: below, the fold hid them on the store's screen, and after the
/// close the Boleta can no longer be recorded.
///
/// A dialog over the cash screen, not a route (ADR-0013 rule 4): cancelling
/// leaves her exactly where she was.
///
/// [onSubmit] closes it and answers `null`, or why it was refused: the dialog
/// then stays open and says so, with her count still there.
Future<void> showCloseSessionDialog(
  BuildContext context, {
  required OpenCashSession session,
  required Future<String?> Function(CashCountInput) onSubmit,
}) => showDialog<void>(
  context: context,
  builder: (_) => _CloseSessionDialog(session: session, onSubmit: onSubmit),
);

class _CloseSessionDialog extends StatefulWidget {
  const _CloseSessionDialog({required this.session, required this.onSubmit});

  final OpenCashSession session;
  final Future<String?> Function(CashCountInput) onSubmit;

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

  final _boleta = BoletaFieldsController();
  bool _issuedConsolidated = false;

  bool _isSubmitting = false;

  /// Why the last attempt was refused.
  String? _refusal;

  @override
  void dispose() {
    _counted.dispose();
    _notes.dispose();
    _boleta.dispose();
    super.dispose();
  }

  void _toggleConsolidated(bool issued) {
    if (issued) _boleta.suggest(widget.session.boletaBook);
    setState(() {
      _issuedConsolidated = issued;
      _refusal = null;
    });
    if (!issued || !_boleta.isEditing) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _boleta.focusFirst();
    });
  }

  void _countEdited() => setState(() => _varianceWarning = null);

  Future<void> _submit() async {
    if (_isSubmitting) return;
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
    setState(() {
      _isSubmitting = true;
      _refusal = null;
    });
    final refusal = await widget.onSubmit((
      countedAmount: counted,
      notes: notes.isEmpty ? null : notes,
      consolidatedBoleta: _issuedConsolidated ? _boleta.value : null,
    ));
    // Already on its way out: closing it again would close the page behind.
    if (!mounted || !ModalRoute.of(context)!.isActive) return;
    if (refusal == null) {
      closeOwnDialog(context);
      return;
    }
    setState(() {
      _isSubmitting = false;
      _refusal = refusal;
    });
  }

  /// What the drawer should hold, what she counted, and her note.
  Widget _count() {
    final counted = Money.parse(_counted.text);
    final variance = counted == null
        ? null
        : counted - widget.session.expectedAmount;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CashSummary(session: widget.session),
        AppSpacing.verticalLg,
        const Text(CashStrings.countedHelp, style: AppTextStyles.bodySecondary),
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
                variance == 0 ? CashStrings.balanced : Money.format(variance),
                style: AppTextStyles.price.copyWith(
                  color: variance == 0 ? AppColors.success : AppColors.danger,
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
        // Under the count, like BR-77's warning (ADR-0039 rule 7).
        if (_varianceWarning case final warning?) ...[
          AppSpacing.verticalMd,
          Text(warning, style: AppTextStyles.error),
        ],
        if (_refusal case final refusal?) ...[
          AppSpacing.verticalMd,
          Text(refusal, style: AppTextStyles.error),
        ],
      ],
    );
  }

  /// BR-43: shown only when some sale has no Boleta.
  List<Widget> _undocumented() {
    final sales = widget.session.undocumented;
    final threshold = {'amount': Money.format(sales.threshold)};
    return [
      const Text(CashStrings.undocumentedTitle, style: AppTextStyles.label),
      if (sales.largeCount > 0) ...[
        CashTotalRow(
          label: AppStrings.replace(CashStrings.undocumentedLarge, {
            ...threshold,
            'count': '${sales.largeCount}',
          }),
          amount: sales.largeAmount,
        ),
        Text(
          AppStrings.replace(CashStrings.undocumentedLargeHelp, threshold),
          style: AppTextStyles.caption,
        ),
      ],
      if (sales.callsForConsolidated) ...[
        CashTotalRow(
          label: AppStrings.replace(CashStrings.undocumentedSmall, {
            ...threshold,
            'count': '${sales.smallCount}',
          }),
          amount: sales.smallAmount,
        ),
        Text(
          AppStrings.replace(CashStrings.consolidatedHelp, threshold),
          style: AppTextStyles.caption,
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _issuedConsolidated,
          onChanged: (issued) => _toggleConsolidated(issued ?? false),
          title: Text(
            AppStrings.replace(CashStrings.consolidatedIssued, {
              'total': Money.format(sales.smallAmount),
            }),
            style: AppTextStyles.body,
          ),
        ),
        if (_issuedConsolidated)
          BoletaFields(controller: _boleta, showsIdNumber: false),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final sales = widget.session.undocumented;
    final hasUndocumented = sales.smallCount > 0 || sales.largeCount > 0;
    // Leaving while it saves would lose the answer, a refusal included.
    return PopScope(
      canPop: !_isSubmitting,
      child: AlertDialog(
        title: const Text(CashStrings.closeTitle),
        content: SizedBox(
          width: hasUndocumented
              ? AppSpacing.checkoutDialogWidth
              : AppSpacing.formColumnWidth,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteractionIfError,
              child: hasUndocumented
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: AppSpacing.xl,
                      children: [
                        // Tab finishes the count before it moves across.
                        Expanded(child: FocusTraversalGroup(child: _count())),
                        Expanded(
                          child: FocusTraversalGroup(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: _undocumented(),
                            ),
                          ),
                        ),
                      ],
                    )
                  : _count(),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).maybePop(),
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
      ),
    );
  }
}
