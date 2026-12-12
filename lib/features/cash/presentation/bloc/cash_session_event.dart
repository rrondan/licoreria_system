part of 'cash_session_bloc.dart';

@freezed
sealed class CashSessionEvent with _$CashSessionEvent {
  const factory CashSessionEvent.opened() = CashSessionOpened;

  const factory CashSessionEvent.sessionUpdated(OpenCashSession? session) =
      CashSessionUpdated;

  /// Whether there is a close to print again (BR-74).
  const factory CashSessionEvent.closedSessionChecked({required bool exists}) =
      CashSessionClosedSessionChecked;

  const factory CashSessionEvent.loadFailed() = CashSessionLoadFailed;

  /// "Reimprimir último cierre".
  const factory CashSessionEvent.closeReprintRequested() =
      CashSessionCloseReprintRequested;

  /// She typed the opening float (BR-70). Céntimos.
  const factory CashSessionEvent.openingSubmitted(int openingFloat) =
      CashSessionOpeningSubmitted;

  /// A withdrawal or a cash deposit, as she typed it (BR-73, BR-77).
  const factory CashSessionEvent.movementSubmitted({
    required CashMovementType type,
    required int amount,
    required String reason,
    required bool allowOverdraw,
  }) = CashSessionMovementSubmitted;

  /// What she counted, and her note (BR-72, BR-78).
  const factory CashSessionEvent.closingSubmitted({
    required int countedAmount,
    String? notes,

    /// The day's consolidated Boleta, if she filled it in (BR-43).
    Boleta? consolidatedBoleta,
  }) = CashSessionClosingSubmitted;

  /// A dialog already said it, so the screen behind need not.
  const factory CashSessionEvent.messageDismissed() =
      CashSessionMessageDismissed;
}
