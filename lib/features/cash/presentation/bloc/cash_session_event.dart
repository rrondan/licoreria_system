part of 'cash_session_bloc.dart';

@freezed
sealed class CashSessionEvent with _$CashSessionEvent {
  const factory CashSessionEvent.opened() = CashSessionOpened;

  const factory CashSessionEvent.sessionUpdated(OpenCashSession? session) =
      CashSessionUpdated;

  const factory CashSessionEvent.loadFailed() = CashSessionLoadFailed;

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
  }) = CashSessionClosingSubmitted;
}
