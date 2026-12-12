part of 'cash_session_bloc.dart';

@freezed
sealed class CashSessionState with _$CashSessionState {
  const factory CashSessionState.loading() = CashSessionLoading;

  /// Reading the session failed before anything was shown.
  const factory CashSessionState.failed(String message) = CashSessionFailed;

  const factory CashSessionState.ready({
    /// `null` while the drawer is closed.
    required OpenCashSession? session,

    /// There is a close to print again (BR-74). Offered with no session open.
    @Default(false) bool hasClosedSession,
    @Default(false) bool isSaving,

    /// The latest close is being queued again, or was a moment ago.
    @Default(false) bool isReprinting,

    /// A refusal or a failure. What was shown stays.
    String? errorMessage,

    /// A confirmation such as "Caja abierta.", replaced by the next action.
    String? notice,
  }) = CashSessionReady;
}
