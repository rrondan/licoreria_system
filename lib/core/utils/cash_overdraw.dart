/// BR-77: money taken out of the drawer — a withdrawal, or a void's cash
/// part — that is more than the cash it should hold. Not refused: she is
/// asked to confirm first, because the count may be what is wrong.
///
/// The one place the comparison is written (PR #11 review, suggestion 8):
/// the withdrawal and void dialogs ask it before sending, and the
/// transaction asks it again of the drawer as it is by then.
abstract final class CashOverdraw {
  /// Whether taking [outgoing] céntimos out leaves the drawer below zero,
  /// against the [expected] cash.
  static bool exceeds({required int outgoing, required int expected}) =>
      outgoing > 0 && outgoing > expected;
}
