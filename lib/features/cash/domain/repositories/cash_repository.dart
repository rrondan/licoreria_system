import 'package:licoreria_system/core/boleta/boleta.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement_type.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_session.dart';
import 'package:licoreria_system/features/cash/domain/entities/open_cash_session.dart';

/// The cash session and its movements — F6, BR-70 to BR-78.
abstract interface class CashRepository {
  /// The open session with its movements, or `null` while the drawer is
  /// closed. Re-emits when the session, a movement or the store's cutoff
  /// changes.
  Stream<OpenCashSession?> watchOpenSession();

  /// Whether any session was ever closed: there is a closing summary to print
  /// again (BR-74).
  Stream<bool> watchHasClosedSession();

  /// Opens a session with [openingFloat] (BR-70). Refused while another one is
  /// open (BR-70, INV-15).
  Future<Result<CashSession, AppError>> openSession({
    required int openingFloat,
    required String userId,
  });

  /// Records a hand-entered movement in the open session. [amount] is signed:
  /// negative for a withdrawal.
  ///
  /// Refused with code `BR-76` when the open session belongs to an earlier
  /// business day: only its close is accepted.
  ///
  /// A withdrawal larger than the expected cash is refused with code `BR-77`
  /// unless [allowOverdraw] says she confirmed it. The dialog asks her before
  /// sending, against the expected cash it showed; this refusal is the guard
  /// for the figure having dropped in between, and its message says so.
  Future<Result<CashMovement, AppError>> recordMovement({
    required CashMovementType type,
    required int amount,
    required String reason,
    required String userId,
    required bool allowOverdraw,
  });

  /// Closes the open session with what she counted. The expected amount and
  /// the variance are computed inside the same transaction, from the movements
  /// as they are at that moment (BR-72), and so is the amount of the day's
  /// consolidated Boleta (BR-43). [consolidatedBoleta] is the paper she
  /// filled in for it, `null` if she has not: the close never waits for it.
  Future<Result<CashSession, AppError>> closeSession({
    required int countedAmount,
    required String? notes,
    required String userId,
    required Boleta? consolidatedBoleta,
  });
}
