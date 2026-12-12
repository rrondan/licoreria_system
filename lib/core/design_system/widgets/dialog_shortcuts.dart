import 'package:flutter/material.dart';

/// The keys of a dialog, which work wherever the keyboard is inside it.
///
/// A click on an empty part takes the focus out of the field and gives it to
/// the nearest scope. With `CallbackShortcuts` alone that is the scope of the
/// route, above the shortcuts, so Enter and the F keys stopped answering. This
/// one keeps a scope of its own under them.
class DialogShortcuts extends StatelessWidget {
  const DialogShortcuts({
    required this.bindings,
    required this.child,
    super.key,
  });

  final Map<ShortcutActivator, VoidCallback> bindings;
  final Widget child;

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: bindings,
    child: FocusScope(autofocus: true, child: child),
  );
}
