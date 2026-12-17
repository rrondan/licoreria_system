import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchasable_packaging.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchasable_product.dart';

part 'purchase_line_draft.freezed.dart';

/// A line of the purchase being written, as she has typed it so far — F5
/// step 2. Any part may be missing; the use case refuses it until none is.
@freezed
sealed class PurchaseLineDraft with _$PurchaseLineDraft {
  const factory PurchaseLineDraft({
    required PurchasableProduct product,

    /// The packaging it arrived in, or null until she chooses one.
    required PurchasablePackaging? packaging,

    /// How many packs arrived; null when the field is empty.
    required int? packs,

    /// The cost of one pack in céntimos; null when the field is empty or not
    /// an amount (BR-120). It may be 0: a free pack is its true cost.
    required int? costPerPack,
  }) = _PurchaseLineDraft;
}
