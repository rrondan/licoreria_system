import 'package:flutter/widgets.dart';

/// How every form presses Save — ADR-0039.
///
/// Wrap the fields in a `Form` with
/// `autovalidateMode: AutovalidateMode.onUserInteractionIfError`, give each
/// `TextFormField` its `validator`, and call this from the Save button:
///
/// - every field is checked at once, so all the errors show together, each
///   under its own field;
/// - the keyboard moves to the first field that failed, so she can fix it
///   without reaching for the mouse;
/// - from then on a field that showed an error is checked again as she types,
///   and its message goes away the moment it is right.
extension ValidatedSubmit on FormState {
  /// Returns `true` when every field is valid.
  bool validateAndFocusFirstError() {
    // `validateGranularly` walks the fields in the order they registered,
    // which is the order they were built: the first one is the topmost.
    final invalid = validateGranularly();
    if (invalid.isEmpty) return true;
    _editableTextIn(invalid.first.context)?.focusNode.requestFocus();
    return false;
  }

  /// The text input inside a form field. A `TextFormField` builds exactly
  /// one; a field without one (a dropdown, a checkbox) is left alone.
  static EditableText? _editableTextIn(BuildContext context) {
    EditableText? found;
    void visit(Element element) {
      if (found != null) return;
      if (element.widget case final EditableText editable) {
        found = editable;
        return;
      }
      element.visitChildElements(visit);
    }

    context.visitChildElements(visit);
    return found;
  }
}
