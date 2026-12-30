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
import 'package:licoreria_system/features/catalog/domain/entities/packaging.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/record_stocktake_usecase.dart';
import 'package:licoreria_system/features/catalog/domain/usecases/stocktake_rules.dart';
import 'package:licoreria_system/features/catalog/presentation/forms/catalog_field_validators.dart';

/// The stocktake of one product (BR-65): she types how many units there are.
///
/// With [countablePacks] she types how many of each there are, in the order
/// given, and the units outside any. The dialog adds them up.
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
  required List<Packaging> countablePacks,
  required Future<String?> Function(int countedUnits) onSubmit,
}) => showDialog<void>(
  context: context,
  builder: (_) => _StocktakeDialog(
    productName: productName,
    currentStock: currentStock,
    countablePacks: countablePacks,
    onSubmit: onSubmit,
  ),
);

class _StocktakeDialog extends StatefulWidget {
  const _StocktakeDialog({
    required this.productName,
    required this.currentStock,
    required this.countablePacks,
    required this.onSubmit,
  });

  final String productName;
  final int currentStock;
  final List<Packaging> countablePacks;
  final Future<String?> Function(int countedUnits) onSubmit;

  @override
  State<_StocktakeDialog> createState() => _StocktakeDialogState();
}

class _StocktakeDialogState extends State<_StocktakeDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _packs = [
    for (final packaging in widget.countablePacks)
      (packaging: packaging, input: _CountInput()),
  ];

  /// The units outside any pack: all of them for a product with none.
  final _looseUnits = _CountInput();
  bool _isSaving = false;
  String? _refusal;

  @override
  void dispose() {
    for (final pack in _packs) {
      pack.input.dispose();
    }
    _looseUnits.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSaving) return;
    if (!_formKey.currentState!.validateAndFocusFirstError()) return;
    final countedUnits = _countedUnits;
    if (countedUnits == null) return;
    setState(() {
      _isSaving = true;
      _refusal = null;
    });
    final refusal = await widget.onSubmit(countedUnits);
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

  void _typed(String _) => setState(() {});

  /// What she typed, in units, or `null` while every field is empty.
  int? get _countedUnits => StocktakeRules.countedUnits(
    packs: [
      for (final pack in _packs)
        (factor: pack.packaging.factor, count: pack.input.count),
    ],
    looseUnits: _looseUnits.count,
  );

  /// `null` while there is no valid number to compare.
  String? get _difference {
    final countedUnits = _countedUnits;
    if (countedUnits == null ||
        countedUnits > RecordStocktakeUseCase.maxCountedUnits) {
      return null;
    }
    final difference = countedUnits - widget.currentStock;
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
                    if (_packs.isEmpty)
                      _CountField(
                        input: _looseUnits,
                        label: const Text(CatalogStrings.countedUnitsLabel),
                        autofocus: true,
                        validator: CatalogFieldValidators.countedUnits,
                        onChanged: _typed,
                      )
                    else ...[
                      for (final (index, pack) in _packs.indexed) ...[
                        _CountField(
                          input: pack.input,
                          label: _PackLabel(pack.packaging),
                          autofocus: index == 0,
                          onChanged: _typed,
                        ),
                        AppSpacing.verticalMd,
                      ],
                      _CountField(
                        input: _looseUnits,
                        label: const Text(CatalogStrings.looseUnitsLabel),
                        onChanged: _typed,
                      ),
                      if (_countedUnits case final total?) ...[
                        AppSpacing.verticalSm,
                        Text(
                          AppStrings.replace(CatalogStrings.stocktakeTotal, {
                            'count': Money.formatQuantity(total),
                          }),
                          style: AppTextStyles.bodyStrong,
                        ),
                      ],
                    ],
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

/// What one field holds, and where its keyboard is.
class _CountInput {
  final controller = TextEditingController();
  final focusNode = FocusNode();

  /// `null` while it is empty.
  int? get count => int.tryParse(controller.text);

  void dispose() {
    controller.dispose();
    focusNode.dispose();
  }
}

/// A field of the count: digits only.
class _CountField extends StatelessWidget {
  const _CountField({
    required this.input,
    required this.label,
    required this.onChanged,
    this.autofocus = false,
    this.validator,
  });

  final _CountInput input;
  final Widget label;
  final ValueChanged<String> onChanged;
  final bool autofocus;
  final FormFieldValidator<String>? validator;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: input.controller,
    focusNode: input.focusNode,
    autofocus: autofocus,
    inputFormatters: TextLimits.wholeNumber,
    decoration: InputDecoration(label: label),
    validator: validator,
    onChanged: onChanged,
  );
}

/// "Caja x20 (20 u.)". A name too long for the field ends in "…", and its
/// factor is always read (BR-119).
class _PackLabel extends StatelessWidget {
  const _PackLabel(this.packaging);

  final Packaging packaging;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Flexible(
        child: Text(
          packaging.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      Text(
        AppStrings.replace(CatalogStrings.countablePackLabel, {
          'packaging': '',
          'factor': Money.formatQuantity(packaging.factor),
        }),
        maxLines: 1,
      ),
    ],
  );
}
