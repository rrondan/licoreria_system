import 'package:freezed_annotation/freezed_annotation.dart';

part 'purchasable_packaging.freezed.dart';

/// A packaging as the purchase sees it: what to scan, what to choose on a
/// line, what price to compare with the new cost (BR-66), and which empties
/// one pack carries (BR-31).
///
/// Built by the purchases datasource from `packagings` and
/// `packaging_returnables`; not a row of any table. The catalog has its own
/// entities, and a feature does not import another one (CLAUDE.md,
/// Architecture). The chilled surcharge is not read: the warning compares the
/// ambient price only.
@freezed
sealed class PurchasablePackaging with _$PurchasablePackaging {
  const factory PurchasablePackaging({
    required String id,
    required String name,
    required int factor,
    required String? barcode,

    /// `type` is `purchase` or `both`: merchandise may arrive in it. A `sale`
    /// one never does.
    required bool isPurchaseType,
    required bool isActive,

    /// Ambient price in céntimos; null when it is bought only (INV-09).
    required int? price,

    /// The returnables one pack carries: the returnable product's id → how
    /// many, in the order they were linked (BR-31). Empty for most.
    ///
    /// A deleted link, or a link to a deleted returnable, carries nothing; an
    /// inactive returnable still does, since its empties leave the store all
    /// the same (BR-32). Unlike the sale, it needs no packaging of factor 1 of
    /// the returnable: the purchase charges no deposit. The returnable's name
    /// and stock are in the same catalog list, which holds every product not
    /// deleted, inactive ones included.
    required Map<String, int> returnables,
  }) = _PurchasablePackaging;

  const PurchasablePackaging._();

  /// Whether a line may take it now: active, and of a type merchandise
  /// arrives in.
  bool get isBuyable => isActive && isPurchaseType;
}
