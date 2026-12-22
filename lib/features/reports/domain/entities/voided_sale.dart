import 'package:freezed_annotation/freezed_annotation.dart';

part 'voided_sale.freezed.dart';

/// A sale taken back: out of what was sold, but still there to look up
/// (BR-102).
@freezed
sealed class VoidedSale with _$VoidedSale {
  const factory VoidedSale({
    required String id,
    required int receiptNumber,

    /// When the sale was made, by the clock, not when it was voided.
    required DateTime occurredAt,

    /// Deposits included.
    required int total,
    required String reason,

    /// The user's name today.
    required String voidedByName,
  }) = _VoidedSale;
}
