import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/core/tab/tab_movement_type.dart';

part 'tab_movement.freezed.dart';

/// One line of a customer's history: a charge or a payment, with the names and
/// the receipt number the screen shows (BR-112).
@freezed
sealed class TabMovement with _$TabMovement {
  const factory TabMovement({
    required String id,
    required TabMovementType type,

    /// Céntimos, always positive: [type] says which way.
    required int amount,
    required int occurredAt,

    /// The sale a charge comes from. `null` on a payment, and on what was owed
    /// before the system (BR-84).
    required int? receiptNumber,
    required String? notes,

    /// How a payment was made.
    required PaymentMethod? method,
    required String userId,
    required String userName,

    /// A payment of the session that is open now: the only ones that can be
    /// voided (BR-83).
    required bool isOfOpenSession,

    /// That open session is of an earlier business day: it is closed before
    /// anything in it is voided (BR-76).
    required bool isOfEarlierDaySession,
    required int? voidedAt,
    required String? voidReason,
    required String? voidedByName,
  }) = _TabMovement;

  const TabMovement._();

  bool get isVoided => voidedAt != null;

  bool get isPayment => type == TabMovementType.payment;

  /// BR-84.
  bool get isPriorDebt =>
      type == TabMovementType.charge && receiptNumber == null;

  /// Whether [userId] may void it: a payment of the open session, their own
  /// unless [mayVoidOthers]; what was owed before, at any time, only whoever
  /// [mayManageCustomers] (BR-83, BR-84). A sale's charge goes with its sale.
  bool isVoidableBy({
    required String? userId,
    required bool mayVoidOthers,
    required bool mayManageCustomers,
  }) {
    if (isVoided) return false;
    if (isPayment) {
      return isOfOpenSession && (this.userId == userId || mayVoidOthers);
    }
    return isPriorDebt && mayManageCustomers;
  }
}
