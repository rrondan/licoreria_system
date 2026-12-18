import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/features/purchases/domain/entities/price_under_cost.dart';

part 'recorded_purchase.freezed.dart';

/// What a recorded purchase changed, read from what was written — F5's last
/// step and BR-66 after recording — and the empties handed to the supplier
/// (BR-32).
@freezed
sealed class RecordedPurchase with _$RecordedPurchase {
  const factory RecordedPurchase({
    required String purchaseId,

    /// The sum of the line subtotals, in céntimos. The empties handed add
    /// nothing to it.
    required int total,

    /// One per product bought, in the order of their first line.
    required List<PurchasedProduct> products,

    /// The supplier's name as the transaction read it (BR-127), or null with
    /// none chosen.
    required String? supplierName,

    /// One per returnable with empties handed, in the order the screen listed
    /// them; a row at 0 moved nothing and is not here.
    required List<HandedReturnableStock> handedReturnables,
  }) = _RecordedPurchase;
}

/// What handing its empties did to one returnable's stock (BR-32).
///
/// [stockBefore] is the stock after this purchase's lines: a returnable also
/// bought on a line shows the lines' change in [RecordedPurchase.products],
/// and then this one.
@freezed
sealed class HandedReturnableStock with _$HandedReturnableStock {
  const factory HandedReturnableStock({
    required String productId,
    required String name,
    required int stockBefore,
    required int stockAfter,
  }) = _HandedReturnableStock;
}

/// One product of a recorded purchase: its stock and cost per unit before and
/// after, and every packaging now priced under the new cost.
@freezed
sealed class PurchasedProduct with _$PurchasedProduct {
  const factory PurchasedProduct({
    required String productId,
    required String name,
    required int stockBefore,
    required int stockAfter,
    required int costBefore,
    required int costAfter,
    required List<PriceUnderCost> underCost,
  }) = _PurchasedProduct;
}
