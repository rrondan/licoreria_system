import 'package:flutter/material.dart';

/// Calls [onHidden] when the tab that holds [child] stops being the one shown.
///
/// The shell keeps every tab alive, so nothing is disposed on the way out: the
/// tickers of the hidden one are what stops.
class OnHidden extends StatefulWidget {
  const OnHidden({required this.onHidden, required this.child, super.key});

  final VoidCallback onHidden;
  final Widget child;

  @override
  State<OnHidden> createState() => _OnHiddenState();
}

class _OnHiddenState extends State<OnHidden> {
  bool _isShown = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final wasShown = _isShown;
    _isShown = TickerMode.valuesOf(context).enabled;
    if (_isShown || !wasShown) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onHidden();
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
