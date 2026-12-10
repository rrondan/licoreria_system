import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:licoreria_system/features/users/domain/usecases/user_input_rules.dart';

/// A text field for a 4-digit PIN: digits only, four at most, hidden as typed.
class PinField extends StatelessWidget {
  const PinField({
    required this.controller,
    required this.label,
    this.autofocus = false,
    this.onSubmitted,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final bool autofocus;
  final ValueChanged<String>? onSubmitted;

  static const int _length = UserInputRules.pinLength;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      autofocus: autofocus,
      obscureText: true,
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(_length),
      ],
      decoration: InputDecoration(labelText: label, counterText: ''),
      onSubmitted: onSubmitted,
    );
  }
}
