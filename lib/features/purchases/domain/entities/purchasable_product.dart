import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchasable_packaging.dart';

part 'purchasable_product.freezed.dart';

/// A product as the purchase sees it, with its packagings not deleted — F5.
///
/// Its stock and average cost are what the screen previews the new cost from
/// (BR-61). The transaction reads them again: the sale in another tab may sell
/// it meanwhile.
@freezed
sealed class PurchasableProduct with _$PurchasableProduct {
  const factory PurchasableProduct({
    required String id,
    required String name,
    required bool isActive,

    /// Base units on hand. May be negative (BR-23).
    required int currentStock,

    /// Céntimos per base unit. 0 means "no cost yet" (BR-61).
    required int averageCost,
    required List<PurchasablePackaging> packagings,
  }) = _PurchasableProduct;

  const PurchasableProduct._();

  /// What a line's picker offers (BR-03): the active packagings merchandise
  /// arrives in, by factor and then by name.
  List<PurchasablePackaging> get purchasePackagings =>
      packagings.where((packaging) => packaging.isBuyable).toList()
        ..sort((a, b) {
          final byFactor = a.factor.compareTo(b.factor);
          return byFactor != 0 ? byFactor : a.name.compareTo(b.name);
        });
}
