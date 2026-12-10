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
    final field = invalid.first.context;
    final focusNode =
        _editableTextIn(field)?.focusNode ?? _firstFocusableIn(field);
    focusNode?.requestFocus();
    return false;
  }

  /// The text input inside a form field. A `TextFormField` builds exactly
  /// one.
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

  /// The first control that can take the keyboard inside a field with no
  /// text input, such as quick add's category buttons (PR #8 review, S7).
  /// A field with nothing focusable (a lone checkbox list) is left alone.
  static FocusNode? _firstFocusableIn(BuildContext context) {
    final outside = Focus.maybeOf(context, createDependency: false);
    FocusNode? found;
    void visit(Element element) {
      if (found != null) return;
      final node = Focus.maybeOf(element, createDependency: false);
      if (node != null &&
          node != outside &&
          node.canRequestFocus &&
          !node.skipTraversal) {
        found = node;
        return;
      }
      element.visitChildElements(visit);
    }

    context.visitChildElements(visit);
    return found;
  }
}
