import 'package:freezed_annotation/freezed_annotation.dart';

part 'purchase_line.freezed.dart';

/// A line the use case checked, as the transaction records it — one
/// `purchase_lines` row and one `purchase` movement (BR-60).
///
/// [factor] is the packaging's factor when the line was written. The
/// transaction reads it again from the packaging and refuses the purchase if
/// it changed (BR-06): the cost she typed was per the old pack.
@freezed
sealed class PurchaseLine with _$PurchaseLine {
  const factory PurchaseLine({
    required String productId,
    required String packagingId,
    required int factor,
    required int packs,

    /// Céntimos per pack. Not stored: `purchase_lines` keeps the cost per base
    /// unit and the exact subtotal.
    required int costPerPack,
  }) = _PurchaseLine;
}
