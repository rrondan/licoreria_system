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
    final words = _normalize(query).split(' ').where((w) => w.isNotEmpty);
    if (words.isEmpty) return const [];
    final matches = [
      for (final packaging in catalog)
        if (words.every(
          _normalize('${packaging.productName} ${packaging.packagingName}')
              .contains,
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

  static String _normalize(String text) {
    final lower = text.toLowerCase();
    final buffer = StringBuffer();
    for (final rune in lower.runes) {
      final char = String.fromCharCode(rune);
      buffer.write(_unaccented[char] ?? char);
    }
    return buffer.toString();
  }

  static const Map<String, String> _unaccented = {
    'á': 'a',
    'é': 'e',
    'í': 'i',
    'ó': 'o',
    'ú': 'u',
    'ü': 'u',
    'ñ': 'n',
  };
}
