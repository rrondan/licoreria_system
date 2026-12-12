/// Waiting for a bloc to answer what a dialog just sent, so the dialog stays
/// open until it was accepted and shows a refusal itself, with everything she
/// typed still there (2026-12-11 walkthrough).
extension Submission<S> on Stream<S> {
  /// The state after the next stretch in which [isBusy] is true: listen first,
  /// then add the event. States emitted before it starts are not the answer.
  /// [orElse] is for a bloc closed meanwhile.
  Future<S> settled(bool Function(S) isBusy, {required S Function() orElse}) =>
      skipWhile((state) => !isBusy(state))
          .firstWhere((state) => !isBusy(state), orElse: orElse);
}
