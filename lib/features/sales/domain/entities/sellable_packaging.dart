import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/features/sales/domain/entities/packaging_deposit.dart';

part 'sellable_packaging.freezed.dart';

/// A packaging as the sales screen sees it: what to show, what to charge and
/// what to snapshot on the line.
///
/// Built by the sales datasource from `products`, `packagings` and
/// `packaging_returnables`; not a row of any table. The catalog has its own
/// entities, and a feature does not import another one (CLAUDE.md,
/// Architecture), so the sale reads the tables it needs itself.
///
/// Returnables are not sellable packagings: they reach a sale only as
/// [deposits] (`01-data-model.md`, `products`).
@freezed
sealed class SellablePackaging with _$SellablePackaging {
  const factory SellablePackaging({
    required String productId,
    required String productName,
    required String packagingId,
    required String packagingName,
    required int factor,
    required String? barcode,

    /// Ambient price in céntimos (BR-02). Never null: a packaging that can be
    /// sold has a price (INV-09), and purchase-only ones are not read.
    required int price,

    /// Absolute surcharge per packaging, in céntimos (BR-16). `0` when none.
    required int chilledSurcharge,
    required bool isChillable,

    /// The packaging a scan adds when nothing else is chosen (BR-05).
    required bool isDefault,
    required int averageCost,

    /// Base units on hand, from the cache (BR-60). May be negative (BR-23).
    required int currentStock,

    /// The product's reorder level in base units (BR-64): at or under it the
    /// search results show the stock as low.
    required int reorderLevel,
    required List<PackagingDeposit> deposits,
  }) = _SellablePackaging;

  const SellablePackaging._();

  /// BR-17: the toggle shows only if the product allows it and this
  /// packaging has a surcharge.
  bool get offersChilled => isChillable && chilledSurcharge > 0;

  bool get carriesReturnables => deposits.isNotEmpty;

  /// Whether [other] charges the customer what this does: the same price,
  /// surcharge, factor and deposits. Cost and stock may differ; they are not
  /// charged. A sale records only a packaging that still charges what the cart
  /// showed (PR #10 review, B1).
  bool chargesTheSameAs(SellablePackaging other) =>
      price == other.price &&
      chilledSurcharge == other.chilledSurcharge &&
      isChillable == other.isChillable &&
      factor == other.factor &&
      deposits.length == other.deposits.length &&
      Iterable<int>.generate(deposits.length).every((i) {
        final a = deposits[i];
        final b = other.deposits[i];
        return a.returnableProductId == b.returnableProductId &&
            a.returnablePackagingId == b.returnablePackagingId &&
            a.quantity == b.quantity &&
            a.deposit == b.deposit;
      });
}
