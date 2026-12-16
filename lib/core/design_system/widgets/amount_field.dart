import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A money input in soles: digits, points and commas. What she typed is turned
/// into céntimos with `Money.parse` (BR-120) by whoever reads it.
///
/// A form field (ADR-0039): its [validator]'s message is written under it.
class AmountField extends StatelessWidget {
  const AmountField({
    required this.controller,
    required this.label,
    this.validator,
    this.autovalidateMode,
    this.focusNode,
    this.autofocus = false,
    this.onChanged,
    this.onSubmitted,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final FormFieldValidator<String>? validator;

  /// [AutovalidateMode.always] when the screen decides when its message
  /// shows (ADR-0039), as the purchase's lines do.
  final AutovalidateMode? autovalidateMode;

  /// Given when the screen moves the keyboard here itself, as a purchase's
  /// line does on Enter in its packs.
  final FocusNode? focusNode;
  final bool autofocus;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      autofocus: autofocus,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[0-9.,]'))],
      decoration: InputDecoration(labelText: label),
      validator: validator,
      autovalidateMode: autovalidateMode,
      onChanged: onChanged,
      onFieldSubmitted: onSubmitted,
    );
  }
}
