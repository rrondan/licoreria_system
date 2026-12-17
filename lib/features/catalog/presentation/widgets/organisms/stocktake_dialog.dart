import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/forms/text_limits.dart';
import 'package:licoreria_system/core/design_system/forms/validated_submit.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/design_system/widgets/close_own_dialog.dart';
import 'package:licoreria_system/core/design_system/widgets/dialog_shortcuts.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/presentation/forms/catalog_field_validators.dart';

/// The stocktake of one product (BR-65): she types how many units there are.
///
/// It stays open until [onSubmit] answers `null`: a refusal shows above the
/// buttons with what she typed still there (ADR-0039 rule 6).
///
/// [currentStock] is the stock when it opened, and only says the difference
/// as she types: what is recorded is taken from the stock at save time.
Future<void> showStocktakeDialog(
  BuildContext context, {
  required String productName,
  required int currentStock,
  required Future<String?> Function(int countedUnits) onSubmit,
}) => showDialog<void>(
  context: context,
  builder: (_) => _StocktakeDialog(
    productName: productName,
    currentStock: currentStock,
    onSubmit: onSubmit,
  ),
);

class _StocktakeDialog extends StatefulWidget {
  const _StocktakeDialog({
    required this.productName,
    required this.currentStock,
    required this.onSubmit,
  });

  final String productName;
  final int currentStock;
  final Future<String?> Function(int countedUnits) onSubmit;

  @override
  State<_StocktakeDialog> createState() => _StocktakeDialogState();
}

class _StocktakeDialogState extends State<_StocktakeDialog> {
  final _formKey = GlobalKey<FormState>();
  final _units = TextEditingController();
  bool _isSaving = false;
  String? _refusal;

  @override
  void dispose() {
    _units.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSaving) return;
    if (!_formKey.currentState!.validateAndFocusFirstError()) return;
    setState(() {
      _isSaving = true;
      _refusal = null;
    });
    final refusal = await widget.onSubmit(int.parse(_units.text.trim()));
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

  /// `null` while there is no valid number to compare.
  String? get _difference {
    final typed = _units.text;
    if (CatalogFieldValidators.countedUnits(typed) != null) return null;
    final difference = int.parse(typed.trim()) - widget.currentStock;
    if (difference == 0) return CatalogStrings.stocktakeDifferenceNone;
    return AppStrings.replace(
      difference > 0
          ? CatalogStrings.stocktakeDifferenceUp
          : CatalogStrings.stocktakeDifferenceDown,
      {'count': Money.formatQuantity(difference.abs())},
    );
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
          title: const Text(CatalogStrings.stocktakeTitle),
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
                    TextFormField(
                      controller: _units,
                      autofocus: true,
                      inputFormatters: TextLimits.wholeNumber,
                      decoration: const InputDecoration(
                        labelText: CatalogStrings.countedUnitsLabel,
                      ),
                      validator: CatalogFieldValidators.countedUnits,
                      onChanged: (_) => setState(() {}),
                    ),
                    if (_difference case final difference?) ...[
                      AppSpacing.verticalSm,
                      Text(difference, style: AppTextStyles.bodyStrong),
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
                child: const Text(CatalogStrings.cancelStocktake),
              ),
            ),
            FilledButton(
              onPressed: _isSaving ? null : _submit,
              child: const Text(CatalogStrings.saveStocktake),
            ),
          ],
        ),
      ),
    );
  }
}
