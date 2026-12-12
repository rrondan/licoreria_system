import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_session_status.dart';

part 'cash_session.freezed.dart';

/// The period between opening and closing the register — *"sesión de caja"*,
/// F6.
///
/// Single type for row and entity (ADR-0023); every field `required`, nullables
/// included. Amounts are céntimos.
@freezed
sealed class CashSession with _$CashSession {
  const factory CashSession({
    required String id,
    required int openedAt,

    /// Cash placed in the drawer when opening — *"monto inicial"* (BR-70).
    required int openingFloat,
    required int? closedAt,

    /// `opening_float + SUM(cash_movements.amount)`, written at close. Cash only
    /// (BR-71).
    required int? expectedAmount,

    /// What she counted, as one total (BR-78).
    required int? countedAmount,

    /// `counted − expected`, recorded as it is (BR-72). May be negative.
    required int? variance,
    required CashSessionStatus status,

    /// Her note on a variance, if she wrote one (BR-72).
    required String? notes,
    required String? consolidatedBoletaSeries,
    required String? consolidatedBoletaNumber,
    required int? consolidatedBoletaAmount,
    required int? consolidatedBoletaThreshold,

    /// Who opened it (BR-112).
    required String openedByUserId,

    /// Who counted and closed it (BR-112). Set once closed — INV-17.
    required String? closedByUserId,
    required int createdAt,
    required int updatedAt,
    required int? deletedAt,
  }) = _CashSession;
}
