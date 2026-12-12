import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement_type.dart';

part 'cash_movement.freezed.dart';

/// Cash that went into or out of the drawer — `cash_movements`.
///
/// **Cash only.** Yape, Plin and card never land here (BR-71). Single type for
/// row and entity (ADR-0023); every field `required`, nullables included.
@freezed
sealed class CashMovement with _$CashMovement {
  const factory CashMovement({
    required String id,
    required String cashSessionId,
    required CashMovementType type,

    /// Céntimos, **signed**: positive in, negative out. A withdrawal of S/ 20 is
    /// `-2000`.
    required int amount,
    required String? saleId,

    /// Mandatory for withdrawals, cash deposits, voids and external withdrawals
    /// (BR-73, INV-16).
    required String? reason,
    required int occurredAt,

    /// Who recorded it (BR-112).
    required String userId,

    /// The tab payment behind it, or behind the void that takes it back
    /// (BR-83). `null` on every other movement.
    required String? tabMovementId,
    required int createdAt,
    required int updatedAt,
    required int? deletedAt,
  }) = _CashMovement;
}
