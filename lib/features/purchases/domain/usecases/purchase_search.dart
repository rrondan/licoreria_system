import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/core/utils/search_text.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchasable_packaging.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchasable_product.dart';

part 'purchase_search.freezed.dart';

/// What looking up what arrived found — BR-03, BR-04.
@freezed
sealed class PurchaseLookup with _$PurchaseLookup {
  /// No packaging of a product not deleted has the code.
  const factory PurchaseLookup.unknown() = PurchaseLookupUnknown;

  /// The code is on more than one packaging: a data error, reported and not
  /// resolved by picking one (BR-04).
  const factory PurchaseLookup.duplicate() = PurchaseLookupDuplicate;

  /// The store stopped selling it, so nobody restocks it (BR-65).
  const factory PurchaseLookup.inactive(PurchasableProduct product) =
      PurchaseLookupInactive;

  /// Active, but no active packaging merchandise arrives in.
  const factory PurchaseLookup.noPurchasePackaging(PurchasableProduct product) =
      PurchaseLookupNoPurchasePackaging;

  /// A line for [product], with [packaging] chosen or still to choose.
  const factory PurchaseLookup.found({
    required PurchasableProduct product,
    required PurchasablePackaging? packaging,
  }) = PurchaseLookupFound;
}

/// Finding what arrived over the catalog the screen already holds — BR-03,
/// BR-04, BR-08. With 50–70 products, both run in memory.
abstract final class PurchaseSearch {
  /// How many name matches the screen lists at most.
  static const int _maxResults = 8;

  /// A unit scanned from the pack (BR-03). The code is looked up among the
  /// packagings of every product in [catalog], active or not, so an inactive
  /// one is reported rather than taken for unknown. The scanned packaging is
  /// chosen only if a line may take it; otherwise she chooses on the line.
  static PurchaseLookup byBarcode(
    List<PurchasableProduct> catalog,
    String barcode,
  ) {
    final owners = [
      for (final product in catalog)
        for (final packaging in product.packagings)
          if (packaging.barcode == barcode) (product, packaging),
    ];
    if (owners.isEmpty) return const PurchaseLookup.unknown();
    if (owners.length > 1) return const PurchaseLookup.duplicate();
    final (product, scanned) = owners.single;
    return _lookup(product, scanned.isBuyable ? scanned : null);
  }

  /// The active products whose name holds every word of [query], the closest
  /// first (BR-08).
  static List<PurchasableProduct> byName(
    List<PurchasableProduct> catalog,
    String query,
  ) {
    if (SearchText.words(query).isEmpty) return const [];
    return SearchText.closestFirst(
      catalog.where((product) => product.isActive),
      query,
      textOf: (product) => product.name,
    ).take(_maxResults).toList();
  }

  /// A product chosen by name: no packaging was scanned.
  static PurchaseLookup forProduct(PurchasableProduct product) =>
      _lookup(product, null);

  /// With exactly one packaging to choose from, it is chosen on its own.
  static PurchaseLookup _lookup(
    PurchasableProduct product,
    PurchasablePackaging? scanned,
  ) {
    if (!product.isActive) return PurchaseLookup.inactive(product);
    final choices = product.purchasePackagings;
    if (choices.isEmpty) return PurchaseLookup.noPurchasePackaging(product);
    return PurchaseLookup.found(
      product: product,
      packaging: scanned ?? (choices.length == 1 ? choices.single : null),
    );
  }
}
