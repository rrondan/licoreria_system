import 'package:flutter/material.dart';
import 'package:licoreria_system/core/boleta/boleta.dart';
import 'package:licoreria_system/core/boleta/boleta_book.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/forms/validated_submit.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/design_system/widgets/boleta_fields.dart';
import 'package:licoreria_system/core/design_system/widgets/close_own_dialog.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale.dart';

/// The Boleta of a sale already made, from the Ventas tab (BR-41): to record
/// the next one of the book, correct a number typed wrong, or take it off a
/// sale it was not for.
///
/// [onSubmit] gets the Boleta the sale has now, `null` to take it off, and
/// answers `null` or why it was refused: the dialog then stays open and says
/// so.
///
/// Enter saves from a field only: on a button it presses that button.
Future<void> showBoletaDialog(
  BuildContext context, {
  required Sale sale,
  required BoletaBook? boletaBook,
  required Future<String?> Function(Boleta?) onSubmit,
}) => showDialog<void>(
  context: context,
  builder: (_) =>
      _BoletaDialog(sale: sale, boletaBook: boletaBook, onSubmit: onSubmit),
);

class _BoletaDialog extends StatefulWidget {
  const _BoletaDialog({
    required this.sale,
    required this.boletaBook,
    required this.onSubmit,
  });

  final Sale sale;
  final BoletaBook? boletaBook;
  final Future<String?> Function(Boleta?) onSubmit;

  @override
  State<_BoletaDialog> createState() => _BoletaDialogState();
}

class _BoletaDialogState extends State<_BoletaDialog> {
  final _formKey = GlobalKey<FormState>();
  final _fields = BoletaFieldsController();
  final _saveFocus = FocusNode();
  bool _isSubmitting = false;

  /// Set from the press on "Quitar boleta" until the question is answered:
  /// the question takes the keyboard only once it is built, so a second Enter
  /// before that frame would open another (PR #21 audit).
  bool _isAsking = false;
  String? _refusal;

  int? get _idNumberRequiredOver {
    final book = widget.boletaBook;
    return book != null && book.requiresIdNumber(widget.sale.total)
        ? book.idNumberThreshold
        : null;
  }

  @override
  void initState() {
    super.initState();
    if (widget.sale.boleta case final recorded?) {
      _fields.fill(recorded);
    } else {
      _fields.suggest(widget.boletaBook);
    }
    _focusFirst();
  }

  @override
  void dispose() {
    _fields.dispose();
    _saveFocus.dispose();
    super.dispose();
  }

  /// Where there is something to type, or on Guardar when there is not.
  void _focusFirst() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_fields.isEditing) {
        _fields.focusFirst();
      } else if (_idNumberRequiredOver != null) {
        _fields.idNumberFocus.requestFocus();
      } else {
        _saveFocus.requestFocus();
      }
    });
  }

  void _save() {
    if (!_formKey.currentState!.validateAndFocusFirstError()) return;
    _submit(_fields.value);
  }

  /// BR-41: nobody is recorded as having taken it off, so it asks first.
  /// Enter goes back, so pressing it twice on "Quitar boleta" loses nothing.
  Future<void> _remove(Boleta recorded) async {
    if (_isSubmitting || _isAsking) return;
    _isAsking = true;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          AppStrings.replace(SalesStrings.boletaRemoveTitle, {
            'boleta': recorded.label,
            'number': '${widget.sale.receiptNumber}',
          }),
        ),
        content: const Text(SalesStrings.boletaRemoveHelp),
        actions: [
          TextButton(
            autofocus: true,
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(SalesStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(SalesStrings.boletaRemoveConfirm),
          ),
        ],
      ),
    );
    _isAsking = false;
    if (!mounted || !(confirmed ?? false)) return;
    await _submit(null);
  }

  Future<void> _submit(Boleta? boleta) async {
    if (_isSubmitting) return;
    setState(() {
      _isSubmitting = true;
      _refusal = null;
    });
    final refusal = await widget.onSubmit(boleta);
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
    _focusFirst();
  }

  @override
  Widget build(BuildContext context) {
    final sale = widget.sale;
    // Leaving while it saves would lose the answer, a refusal included.
    return PopScope(
      canPop: !_isSubmitting,
      child: AlertDialog(
        title: Text(
          AppStrings.replace(SalesStrings.boletaTitle, {
            'number': '${sale.receiptNumber}',
          }),
        ),
        content: SizedBox(
          width: AppSpacing.exchangeDialogWidth,
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteractionIfError,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // The floating labels rise above the fields.
                AppSpacing.verticalSm,
                BoletaFields(
                  controller: _fields,
                  onSubmitted: _save,
                  idNumberRequiredOver: _idNumberRequiredOver,
                ),
                if (_refusal case final refusal?) ...[
                  AppSpacing.verticalMd,
                  Text(refusal, style: AppTextStyles.error),
                ],
              ],
            ),
          ),
        ),
        actions: [
          if (sale.boleta case final recorded?)
            TextButton(
              style: TextButton.styleFrom(foregroundColor: AppColors.danger),
              onPressed: () => _remove(recorded),
              child: const Text(SalesStrings.boletaRemove),
            ),
          TextButton(
            onPressed: () => Navigator.of(context).maybePop(),
            child: const Text(SalesStrings.cancel),
          ),
          FilledButton(
            focusNode: _saveFocus,
            onPressed: _save,
            child: const Text(SalesStrings.boletaSave),
          ),
        ],
      ),
    );
  }
}
