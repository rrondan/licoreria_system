import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/forms/text_limits.dart';
import 'package:licoreria_system/core/design_system/forms/validated_submit.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/design_system/widgets/close_own_dialog.dart';
import 'package:licoreria_system/core/design_system/widgets/dialog_shortcuts.dart';
import 'package:licoreria_system/core/ruc/ruc_rules.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';
import 'package:licoreria_system/features/purchases/domain/entities/supplier.dart';
import 'package:licoreria_system/features/purchases/presentation/forms/supplier_field_validators.dart';

/// What she typed about a supplier, trimmed.
typedef SupplierInput = ({String name, String ruc, String phone, String notes});

/// Registers a supplier, or edits [supplier] — BR-127.
///
/// [onSubmit] answers why it was refused, or `null` when it was saved. The
/// dialog stays open with what she typed until it is saved, and then gives
/// back the name saved; `null` when she cancels.
Future<String?> showSupplierDialog(
  BuildContext context, {
  required Future<String?> Function(SupplierInput) onSubmit,
  Supplier? supplier,
}) => showDialog<String>(
  context: context,
  barrierDismissible: false,
  builder: (_) => _SupplierDialog(supplier: supplier, onSubmit: onSubmit),
);

class _SupplierDialog extends StatefulWidget {
  const _SupplierDialog({required this.supplier, required this.onSubmit});

  final Supplier? supplier;
  final Future<String?> Function(SupplierInput) onSubmit;

  @override
  State<_SupplierDialog> createState() => _SupplierDialogState();
}

/// The frame is the customers dialogs', copied: a feature does not import
/// another. A refusal shows above the buttons with everything she typed
/// still there.
class _SupplierDialogState extends State<_SupplierDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.supplier?.name);
  late final _ruc = TextEditingController(text: widget.supplier?.ruc);
  late final _phone = TextEditingController(text: widget.supplier?.phone);
  late final _notes = TextEditingController(text: widget.supplier?.notes);
  bool _isSubmitting = false;
  String? _refusal;

  @override
  void dispose() {
    _name.dispose();
    _ruc.dispose();
    _phone.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validateAndFocusFirstError()) return;
    final input = (
      name: _name.text.trim(),
      ruc: _ruc.text.trim(),
      phone: _phone.text.trim(),
      notes: _notes.text.trim(),
    );
    setState(() {
      _isSubmitting = true;
      _refusal = null;
    });
    final refusal = await widget.onSubmit(input);
    // Already on its way out: closing it again would close the page behind.
    if (!mounted || !ModalRoute.of(context)!.isActive) return;
    if (refusal == null) {
      closeOwnDialog(context, input.name);
      return;
    }
    setState(() {
      _isSubmitting = false;
      _refusal = refusal;
    });
  }

  void _cancel() => Navigator.of(context).maybePop();

  @override
  Widget build(BuildContext context) {
    // Leaving while it saves would lose the answer, a refusal included.
    return PopScope(
      canPop: !_isSubmitting,
      child: DialogShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.enter): _submit,
          const SingleActivator(LogicalKeyboardKey.numpadEnter): _submit,
        },
        child: AlertDialog(
          title: Text(
            widget.supplier == null
                ? PurchasesStrings.newSupplier
                : PurchasesStrings.editSupplier,
          ),
          content: SizedBox(
            width: AppSpacing.credentialPanelWidth,
            child: SingleChildScrollView(
              child: Form(
                key: _formKey,
                autovalidateMode: AutovalidateMode.onUserInteractionIfError,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Room for the first field's floating label.
                    AppSpacing.verticalXs,
                    TextFormField(
                      controller: _name,
                      autofocus: true,
                      maxLength: TextLimits.name,
                      buildCounter: TextLimits.counter,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: PurchasesStrings.supplierNameLabel,
                      ),
                      validator: SupplierFieldValidators.name,
                    ),
                    AppSpacing.verticalMd,
                    TextFormField(
                      controller: _ruc,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(RucRules.length),
                      ],
                      decoration: const InputDecoration(
                        labelText: PurchasesStrings.supplierRucLabel,
                        hintText: PurchasesStrings.rucHint,
                      ),
                      validator: SupplierFieldValidators.ruc,
                    ),
                    AppSpacing.verticalMd,
                    TextFormField(
                      controller: _phone,
                      maxLength: TextLimits.phone,
                      buildCounter: TextLimits.counter,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: PurchasesStrings.supplierPhoneLabel,
                      ),
                    ),
                    AppSpacing.verticalMd,
                    TextFormField(
                      controller: _notes,
                      maxLength: TextLimits.reason,
                      buildCounter: TextLimits.counter,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: PurchasesStrings.supplierNotesLabel,
                        hintText: PurchasesStrings.supplierNotesHint,
                      ),
                    ),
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
                onPressed: _isSubmitting ? null : _cancel,
                child: const Text(AppStrings.cancel),
              ),
            ),
            FilledButton(
              onPressed: _isSubmitting ? null : _submit,
              child: Text(
                _isSubmitting
                    ? PurchasesStrings.supplierSaving
                    : PurchasesStrings.supplierSave,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
