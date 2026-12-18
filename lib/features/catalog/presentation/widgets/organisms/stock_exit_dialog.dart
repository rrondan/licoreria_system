import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/forms/text_limits.dart';
import 'package:licoreria_system/core/design_system/forms/validated_submit.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/design_system/widgets/amount_field.dart';
import 'package:licoreria_system/core/design_system/widgets/close_own_dialog.dart';
import 'package:licoreria_system/core/design_system/widgets/dialog_shortcuts.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/stock_exit_type.dart';
import 'package:licoreria_system/features/catalog/presentation/forms/catalog_field_validators.dart';

/// What she typed for a stock exit. [amount] is what was paid in cash for an
/// external withdrawal, in céntimos, or `null` for nothing (BR-63).
typedef StockExitInput = ({
  StockExitType type,
  int units,
  String reason,
  int? amount,
});

/// Merchandise of one product that left without a sale (F8, BR-62): the type,
/// the units, the reason and, for an external withdrawal, what was paid.
///
/// It stays open until [onSubmit] answers `null`: a refusal shows above the
/// buttons with what she typed still there (ADR-0039 rule 6).
///
/// [currentStock] is the stock when it opened, and only says what would be
/// left as she types: what is recorded is taken from the stock at save time.
Future<void> showStockExitDialog(
  BuildContext context, {
  required String productName,
  required int currentStock,
  required Future<String?> Function(StockExitInput exit) onSubmit,
}) => showDialog<void>(
  context: context,
  builder: (_) => _StockExitDialog(
    productName: productName,
    currentStock: currentStock,
    onSubmit: onSubmit,
  ),
);

/// What the dialog says about each type.
extension on StockExitType {
  String get label => switch (this) {
    StockExitType.shrinkage => CatalogStrings.stockExitShrinkage,
    StockExitType.ownUse => CatalogStrings.stockExitOwnUse,
    StockExitType.externalWithdrawal =>
      CatalogStrings.stockExitExternalWithdrawal,
  };

  String get help => switch (this) {
    StockExitType.shrinkage => CatalogStrings.stockExitShrinkageHelp,
    StockExitType.ownUse => CatalogStrings.stockExitOwnUseHelp,
    StockExitType.externalWithdrawal =>
      CatalogStrings.stockExitExternalWithdrawalHelp,
  };

  String get reasonHint => switch (this) {
    StockExitType.shrinkage => CatalogStrings.stockExitShrinkageReasonHint,
    StockExitType.ownUse => CatalogStrings.stockExitOwnUseReasonHint,
    StockExitType.externalWithdrawal =>
      CatalogStrings.stockExitExternalWithdrawalReasonHint,
  };
}

class _StockExitDialog extends StatefulWidget {
  const _StockExitDialog({
    required this.productName,
    required this.currentStock,
    required this.onSubmit,
  });

  final String productName;
  final int currentStock;
  final Future<String?> Function(StockExitInput exit) onSubmit;

  @override
  State<_StockExitDialog> createState() => _StockExitDialogState();
}

class _StockExitDialogState extends State<_StockExitDialog> {
  final _formKey = GlobalKey<FormState>();
  final _units = TextEditingController();
  final _reason = TextEditingController();
  final _amount = TextEditingController();
  StockExitType? _type;
  bool _isSaving = false;
  String? _refusal;

  bool get _mayBePaid => _type == StockExitType.externalWithdrawal;

  @override
  void dispose() {
    _units.dispose();
    _reason.dispose();
    _amount.dispose();
    super.dispose();
  }

  void _typeChosen(StockExitType? type) {
    setState(() {
      _type = type;
      _refusal = null;
      // Hidden, it is neither checked nor recorded, and it comes back empty.
      if (!_mayBePaid) _amount.clear();
    });
  }

  Future<void> _submit() async {
    if (_isSaving) return;
    if (!_formKey.currentState!.validateAndFocusFirstError()) return;
    setState(() {
      _isSaving = true;
      _refusal = null;
    });
    final refusal = await widget.onSubmit((
      type: _type!,
      units: int.parse(_units.text.trim()),
      reason: _reason.text.trim(),
      amount: _mayBePaid ? Money.parse(_amount.text) : null,
    ));
    // Already on its way out: closing it again would close the page behind.
    if (!mounted || !ModalRoute.of(context)!.isActive) return;
    if (refusal == null) {
      closeOwnDialog(context);
      return;
    }
    setState(() {
      _isSaving = false;
      _refusal = refusal;
    });
  }

  void _cancel() => Navigator.of(context).maybePop();

  /// `null` while there is no valid number to take away.
  int? get _stockAfter {
    final typed = _units.text;
    if (CatalogFieldValidators.exitUnits(typed) != null) return null;
    return widget.currentStock - int.parse(typed.trim());
  }

  @override
  Widget build(BuildContext context) {
    // Leaving while it saves would lose the answer, a refusal included.
    return PopScope(
      canPop: !_isSaving,
      child: DialogShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.enter): _submit,
          const SingleActivator(LogicalKeyboardKey.numpadEnter): _submit,
        },
        child: AlertDialog(
          title: const Text(CatalogStrings.recordStockExit),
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
                    Text(
                      AppStrings.replace(CatalogStrings.stocktakeSubtitle, {
                        'name': widget.productName,
                        'count': Money.formatQuantity(widget.currentStock),
                      }),
                      style: AppTextStyles.bodySecondary,
                    ),
                    AppSpacing.verticalMd,
                    // The dialog's Enter saves. On the type it opens the list.
                    Shortcuts(
                      shortcuts: const {
                        SingleActivator(LogicalKeyboardKey.enter):
                            ActivateIntent(),
                        SingleActivator(LogicalKeyboardKey.numpadEnter):
                            ActivateIntent(),
                      },
                      child: DropdownButtonFormField<StockExitType>(
                        initialValue: _type,
                        autofocus: true,
                        decoration: InputDecoration(
                          labelText: CatalogStrings.stockExitTypeLabel,
                          helperText: _type?.help,
                          helperMaxLines: 2,
                        ),
                        items: [
                          for (final type in StockExitType.values)
                            DropdownMenuItem(
                              value: type,
                              child: Text(type.label),
                            ),
                        ],
                        validator: CatalogFieldValidators.exitType,
                        // Its list, open over the dialog, would be what the
                        // answer closes.
                        onChanged: _isSaving ? null : _typeChosen,
                      ),
                    ),
                    AppSpacing.verticalMd,
                    TextFormField(
                      controller: _units,
                      inputFormatters: TextLimits.wholeNumber,
                      decoration: const InputDecoration(
                        labelText: CatalogStrings.stockExitUnitsLabel,
                      ),
                      validator: CatalogFieldValidators.exitUnits,
                      onChanged: (_) => setState(() {}),
                    ),
                    if (_stockAfter case final after?) ...[
                      AppSpacing.verticalSm,
                      _StockAfter(units: after),
                    ],
                    AppSpacing.verticalMd,
                    TextFormField(
                      controller: _reason,
                      maxLength: TextLimits.reason,
                      buildCounter: TextLimits.counter,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText: CatalogStrings.stockExitReasonLabel,
                        hintText: (_type ?? StockExitType.shrinkage).reasonHint,
                      ),
                      validator: CatalogFieldValidators.exitReason,
                    ),
                    if (_mayBePaid) ...[
                      AppSpacing.verticalMd,
                      AmountField(
                        controller: _amount,
                        label: CatalogStrings.stockExitAmountLabel,
                        validator: CatalogFieldValidators.exitAmount,
                        onChanged: (_) => setState(() => _refusal = null),
                      ),
                    ],
                    if (_refusal case final refusal?) ...[
                      AppSpacing.verticalMd,
                      Text(refusal, style: AppTextStyles.error),
                    ],
                  ],
                ),
              ),
            ),
          ),
          actions: [
            // With the keyboard on it, Enter cancels rather than saves.
            CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.enter): _cancel,
                const SingleActivator(LogicalKeyboardKey.numpadEnter): _cancel,
              },
              child: TextButton(
                onPressed: _isSaving ? null : _cancel,
                child: const Text(CatalogStrings.cancelStockExit),
              ),
            ),
            FilledButton(
              onPressed: _isSaving ? null : _submit,
              child: const Text(CatalogStrings.saveStockExit),
            ),
          ],
        ),
      ),
    );
  }
}

/// What the stock would be. More leaving than there is, is a warning: it means
/// that goods came in unrecorded (BR-23).
class _StockAfter extends StatelessWidget {
  const _StockAfter({required this.units});

  final int units;

  @override
  Widget build(BuildContext context) {
    // Something always leaves, so a stock under zero is more than there was.
    final isOverStock = units < 0;
    return Text(
      AppStrings.replace(
        isOverStock
            ? CatalogStrings.stockExitOverStock
            : CatalogStrings.stockExitStockAfter,
        {'count': Money.formatQuantity(units)},
      ),
      style: isOverStock
          ? AppTextStyles.bodyStrong.copyWith(color: AppColors.warning)
          : AppTextStyles.bodyStrong,
    );
  }
}
