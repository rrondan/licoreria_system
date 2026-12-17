import 'package:flutter/widgets.dart';

/// Closes the dialog that [context] is in, with [result], once its save
/// answered.
///
/// `Navigator.pop` closes whatever is on top, and something may have opened
/// over the dialog while it saved: closing the window asks about a purchase
/// half written. That question stays, and the dialog under it goes.
void closeOwnDialog<T extends Object?>(BuildContext context, [T? result]) {
  final route = ModalRoute.of(context)!;
  final navigator = Navigator.of(context);
  if (route.isCurrent) {
    navigator.pop(result);
  } else {
    navigator.removeRoute(route, result);
  }
}
