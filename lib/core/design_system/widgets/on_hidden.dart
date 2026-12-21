import 'package:flutter/material.dart';

/// Calls [onHidden] when the tab that holds [child] stops being the one shown,
/// and [onShown] when it is shown again.
///
/// The shell keeps every tab alive, so nothing is disposed on the way out: the
/// tickers of the hidden one are what stops.
class OnHidden extends StatefulWidget {
  const OnHidden({required this.child, this.onHidden, this.onShown, super.key});

  final VoidCallback? onHidden;
  final VoidCallback? onShown;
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
    if (_isShown == wasShown) return;
    final shown = _isShown;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) (shown ? widget.onShown : widget.onHidden)?.call();
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
