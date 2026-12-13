import 'dart:async';

import 'package:flutter/widgets.dart';

/// Scrolls the widget of [key] into view after this frame, only as far as it
/// has to, down or up. One already in sight does not move.
void revealAfterFrame(GlobalKey key) =>
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final policy in [
        ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      ]) {
        final shown = key.currentContext;
        if (shown == null) return;
        unawaited(Scrollable.ensureVisible(shown, alignmentPolicy: policy));
      }
    });
