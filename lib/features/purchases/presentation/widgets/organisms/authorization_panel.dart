import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:licoreria_system/core/auth/pin_format.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/widgets/centered_panel.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';

/// What the assistant sees in Compras until the administrator types her PIN
/// (BR-115). It shows no cost (BR-110).
///
/// "Autorizar" stays disabled until the PIN has its 4 digits, so a shorter
/// one is never checked and never counts towards the wait (BR-117).
class AuthorizationPanel extends StatefulWidget {
  const AuthorizationPanel({
    required this.administratorName,
    required this.pin,
    required this.checking,
    required this.errorMessage,
    required this.onPinChanged,
    required this.onAuthorize,
    super.key,
  });

  final String administratorName;

  /// As the bloc holds it: emptied after a wrong PIN, and the field keeps the
  /// keyboard so she types again without a click.
  final String pin;
  final bool checking;
  final String? errorMessage;
  final ValueChanged<String> onPinChanged;
  final VoidCallback onAuthorize;

  @override
  State<AuthorizationPanel> createState() => _AuthorizationPanelState();
}

class _AuthorizationPanelState extends State<AuthorizationPanel> {
  late final _controller = TextEditingController(text: widget.pin);
  final _focus = FocusNode();

  bool get _canAuthorize =>
      !widget.checking && widget.pin.length == PinFormat.length;

  @override
  void didUpdateWidget(AuthorizationPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_controller.text != widget.pin) {
      _controller.text = widget.pin;
      // After the frame: the field was disabled while the PIN was checked,
      // and a disabled field refuses the keyboard.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focus.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _submit() {
    if (_canAuthorize) widget.onAuthorize();
  }

  @override
  Widget build(BuildContext context) {
    return CenteredPanel(
      title: PurchasesStrings.title,
      subtitle: PurchasesStrings.authorizationPanel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.lg,
        children: [
          TextField(
            controller: _controller,
            focusNode: _focus,
            autofocus: true,
            obscureText: true,
            enabled: !widget.checking,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(PinFormat.length),
            ],
            decoration: InputDecoration(
              labelText: AppStrings.replace(PurchasesStrings.pinOf, {
                'name': widget.administratorName,
              }),
              errorText: widget.errorMessage,
              errorMaxLines: 2,
            ),
            onChanged: widget.onPinChanged,
            onSubmitted: (_) => _submit(),
          ),
          FilledButton(
            onPressed: _canAuthorize ? widget.onAuthorize : null,
            child: const Text(PurchasesStrings.authorize),
          ),
        ],
      ),
    );
  }
}
