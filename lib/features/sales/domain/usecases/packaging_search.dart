import 'package:licoreria_system/core/utils/search_text.dart';
import 'package:licoreria_system/features/sales/domain/entities/sellable_packaging.dart';

/// Finding a packaging at the counter — BR-04, BR-05, BR-08.
///
/// Both lookups run over the in-memory list the screen already holds: with
/// 50–70 products the name filter needs no index (BR-08), and the barcode is
/// matched against the same list so a scan never waits on the database.
abstract final class PackagingSearch {
  /// How many name matches the screen lists at most.
  static const int _maxResults = 8;

  /// Every packaging whose code is [barcode]. More than one is a data error
  /// the screen reports rather than resolves by picking the first (BR-04).
  static List<SellablePackaging> byBarcode(
    List<SellablePackaging> catalog,
    String barcode,
  ) => [
    for (final packaging in catalog)
      if (packaging.barcode == barcode) packaging,
  ];

  /// Packagings whose product and packaging name hold every word of [query],
  /// ignoring case and accents. Products keep the catalog's order; within
  /// each, the default packaging comes first (BR-05), then the others by
  /// factor, smallest first.
  static List<SellablePackaging> byName(
    List<SellablePackaging> catalog,
    String query,
  ) {
    if (SearchText.words(query).isEmpty) return const [];
    final matches = [
      for (final packaging in catalog)
        if (SearchText.matches(
          '${packaging.productName} ${packaging.packagingName}',
          query,
        ))
          packaging,
    ];
    final productOrder = <String, int>{};
    for (final packaging in matches) {
      productOrder.putIfAbsent(packaging.productId, () => productOrder.length);
    }
    matches.sort((a, b) {
      final byProduct = productOrder[a.productId]!.compareTo(
        productOrder[b.productId]!,
      );
      if (byProduct != 0) return byProduct;
      if (a.isDefault != b.isDefault) return a.isDefault ? -1 : 1;
      return a.factor.compareTo(b.factor);
    });
    return matches.take(_maxResults).toList();
  }
}
