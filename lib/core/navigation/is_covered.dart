import 'package:flutter/widgets.dart';

/// Whether something is open over the page [context] is in: over its own
/// route, or over the shell, where a dialog leaves the route of a tab on top
/// of its own navigator.
///
/// Ask before taking the focus when an answer arrives: a field under a
/// question must not get what the scanner types.
bool isCovered(BuildContext context) {
  var route = ModalRoute.of(context);
  while (route != null) {
    if (!route.isCurrent) return true;
    final navigator = route.navigator;
    if (navigator == null) return true;
    route = ModalRoute.of(navigator.context);
  }
  return false;
}
