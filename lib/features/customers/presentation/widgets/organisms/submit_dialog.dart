import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:licoreria_system/core/design_system/forms/validated_submit.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/design_system/widgets/close_own_dialog.dart';
import 'package:licoreria_system/core/design_system/widgets/dialog_shortcuts.dart';
import 'package:licoreria_system/features/customers/constants/customers_strings.dart';

/// Why a command was refused. [mayConfirm]: she may go ahead all the same
/// (BR-77), and the next press sends it again saying so.
typedef SubmitRefusal = ({String message, bool mayConfirm});

/// The frame of the four customers dialogs: a title, [children] as the form,
/// Cancelar and a confirm button that Enter presses too.
///
/// It stays open until [onSubmit] answers `null`: a refusal shows above the
/// buttons with everything she typed still there (2026-12-11 walkthrough).
class SubmitDialog extends StatefulWidget {
  const SubmitDialog({
    required this.title,
    required this.confirmLabel,
    required this.onSubmit,
    required this.children,
    super.key,
  });

  final String title;
  final String confirmLabel;

  /// Called once the form is valid. `confirmed` says she was asked and went
  /// ahead.
  final Future<SubmitRefusal?> Function({required bool confirmed}) onSubmit;
  final List<Widget> children;

  @override
  State<SubmitDialog> createState() => _SubmitDialogState();
}

class _SubmitDialogState extends State<SubmitDialog> {
  final _formKey = GlobalKey<FormState>();
  bool _isSubmitting = false;
  SubmitRefusal? _refusal;

  bool get _isAsking => _refusal?.mayConfirm ?? false;

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validateAndFocusFirstError()) return;
    final confirmed = _isAsking;
    setState(() {
      _isSubmitting = true;
      _refusal = null;
    });
    final refusal = await widget.onSubmit(confirmed: confirmed);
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
          title: Text(widget.title),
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
                    ...widget.children,
                    if (_refusal case final refusal?) ...[
                      AppSpacing.verticalMd,
                      Text(refusal.message, style: AppTextStyles.error),
                    ],
                  ],
                ),
              ),
            ),
          ),
          actions: [
            // With the keyboard on it, Enter cancels rather than confirms.
            CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.enter): _cancel,
                const SingleActivator(LogicalKeyboardKey.numpadEnter): _cancel,
              },
              child: TextButton(
                onPressed: _isSubmitting ? null : _cancel,
                child: const Text(CustomersStrings.cancel),
              ),
            ),
            FilledButton(
              onPressed: _isSubmitting ? null : _submit,
              child: Text(switch ((_isSubmitting, _isAsking)) {
                (true, _) => CustomersStrings.saving,
                (false, true) => CustomersStrings.voidAnyway,
                (false, false) => widget.confirmLabel,
              }),
            ),
          ],
        ),
      ),
    );
  }

  void _cancel() => Navigator.of(context).maybePop();
}
