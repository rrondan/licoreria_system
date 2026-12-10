import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The recovery code as she copies it from paper: `XXXX-XXXX-XXXX`.
///
/// The dashes appear on their own as she types (BR-116), so what is on screen
/// looks like what is on the paper. She may type them or not; either way the
/// field ends up with the same text, and the use case strips them again.
class RecoveryCodeField extends StatelessWidget {
  const RecoveryCodeField({
    required this.controller,
    required this.label,
    required this.hint,
    this.validator,
    this.autofocus = false,
    this.onSubmitted,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final FormFieldValidator<String>? validator;
  final bool autofocus;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      autofocus: autofocus,
      autocorrect: false,
      enableSuggestions: false,
      textCapitalization: TextCapitalization.characters,
      inputFormatters: [RecoveryCodeInputFormatter()],
      decoration: InputDecoration(labelText: label, hintText: hint),
      validator: validator,
      onFieldSubmitted: onSubmitted,
    );
  }
}

/// Upper-cases, keeps letters and digits only, caps at twelve, and puts a dash
/// between groups of four.
///
/// A dash is added only once the next group has started — `RECU`, then `RECU-P`
/// — so Backspace never has a trailing dash to fight. Deleting a dash on its own
/// deletes the character beside it instead, or the formatter would put the dash
/// straight back and the key would seem dead: Backspace takes the one before
/// the dash, Delete the one after it (PR #5 review S1). The two are told apart
/// by the cursor: Backspace moves it left, Delete leaves it where it was.
class RecoveryCodeInputFormatter extends TextInputFormatter {
  static const int groupLength = 4;
  static const int length = 12;
  static const String separator = '-';

  static final RegExp _notAllowed = RegExp('[^A-Z0-9]');

  static String _clean(String text) =>
      text.toUpperCase().replaceAll(_notAllowed, '');

  /// `RECUPERA2345` → `RECU-PERA-2345`; a partial code is grouped as far as it
  /// goes.
  static String format(String raw) => [
    for (var start = 0; start < raw.length; start += groupLength)
      raw.substring(start, min(start + groupLength, raw.length)),
  ].join(separator);

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final cursor = newValue.selection.isValid
        ? newValue.selection.end.clamp(0, newValue.text.length)
        : newValue.text.length;
    var raw = _clean(newValue.text);
    var rawCursor = _clean(newValue.text.substring(0, cursor)).length;

    final onlyADashWentAway =
        raw == _clean(oldValue.text) &&
        newValue.text.length < oldValue.text.length;
    if (onlyADashWentAway) {
      final wasBackspace =
          !oldValue.selection.isValid ||
          newValue.selection.end < oldValue.selection.end;
      if (wasBackspace && rawCursor > 0) {
        raw = raw.substring(0, rawCursor - 1) + raw.substring(rawCursor);
        rawCursor--;
      } else if (!wasBackspace && rawCursor < raw.length) {
        raw = raw.substring(0, rawCursor) + raw.substring(rawCursor + 1);
      }
    }

    if (raw.length > length) raw = raw.substring(0, length);
    rawCursor = min(rawCursor, raw.length);

    final text = format(raw);
    final dashesBefore = rawCursor == 0 ? 0 : (rawCursor - 1) ~/ groupLength;
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: rawCursor + dashesBefore),
    );
  }
}
