import 'dart:async';

/// Waiting for a bloc to answer what a dialog just sent, so the dialog stays
/// open until it was accepted and shows a refusal itself, with everything she
/// typed still there (2026-12-11 walkthrough).
extension Submission<S> on Stream<S> {
  /// How long a bloc has to go busy after the event: its handler does it
  /// before its first `await`, so this only runs out when the handler
  /// returned without doing anything (audit of PR #16, S1).
  static const Duration startWindow = Duration(seconds: 3);

  /// The state after the next stretch in which [isBusy] is true: listen first,
  /// then add the event. States emitted before it starts are not the answer.
  ///
  /// [orElse] is for a bloc closed meanwhile. `null` is for a bloc that never
  /// went busy within [startWithin]: the event was dropped, nothing was
  /// recorded, and the dialog must say so rather than wait for ever. Once the
  /// stretch has begun there is no limit: recording may take as long as it
  /// takes.
  Future<S?> settled(
    bool Function(S) isBusy, {
    required S Function() orElse,
    Duration startWithin = startWindow,
  }) async {
    final answer = Completer<S?>();
    var started = false;
    final subscription = listen(
      (state) {
        if (answer.isCompleted) return;
        if (isBusy(state)) {
          started = true;
        } else if (started) {
          answer.complete(state);
        }
      },
      onDone: () {
        if (!answer.isCompleted) answer.complete(orElse());
      },
    );
    final timer = Timer(startWithin, () {
      if (!started && !answer.isCompleted) answer.complete(null);
    });
    try {
      return await answer.future;
    } finally {
      timer.cancel();
      unawaited(subscription.cancel());
    }
  }
}
