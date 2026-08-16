/// Every piece of text the catalog shows — ADR-0012, rule 2.
///
/// English identifiers, Spanish values. Rule 4 is the one that gets broken in
/// practice — the reference project left 19 literals in `presentation/` including
/// five in a screen whose strings class already existed — so the rule here is
/// absolute: **no visible literal outside this file**, placeholders included.
abstract final class CatalogStrings {
  static const String pageTitle = 'Catálogo';

  static const String searchHint = 'Buscar por nombre o escanear código';

  static const String searchLabel = 'Buscar producto';

  /// Shown under the field, so the shopkeeper knows Enter does something
  /// different from typing. It is also how the scanner behaves: it types the code
  /// and presses Enter (BR-92).
  static const String barcodeHint = 'Enter busca por código de barras exacto';

  static const String loading = 'Cargando el catálogo…';

  static const String emptyCatalog =
      'Todavía no hay productos. Se cargan en la sesión de alta del catálogo.';

  /// `{term}` is replaced with what she typed.
  static const String emptySearch = 'Ningún producto coincide con "{term}".';

  /// `{barcode}` is replaced with the code that was scanned.
  static const String barcodeNotFound =
      'Ningún producto tiene el código {barcode}.';

  static const String barcodeFound = 'Producto encontrado por código.';

  static const String clearSearch = 'Limpiar búsqueda';

  // ------------------------------------------------------------- Product row

  static const String stockLabel = 'Stock';

  /// The unit stock is carried in. Never packs — BR-01.
  static const String baseUnits = 'unidades';

  static const String outOfStock = 'Sin stock';

  static const String belowReorderLevel = 'Bajo el mínimo';

  /// Negative stock is information, not an error to hide (BR-23).
  static const String negativeStock = 'Stock negativo';

  static const String inactive = 'Inactivo';

  static const String returnable = 'Envase';

  static const String chillable = 'Permite frío';

  // --------------------------------------------------------- Packaging lines

  static const String packagingsLabel = 'Presentaciones';

  /// `{factor}` is replaced with the number of base units.
  static const String factorSuffix = '× {factor}';

  static const String noBarcode = 'Sin código';

  static const String purchaseOnly = 'Solo compra';

  static const String defaultPackaging = 'Por defecto';

  /// `{amount}` is replaced with the already-formatted surcharge.
  static const String chilledSurcharge = 'Helada +{amount}';

  static const String noPrice = 'Sin precio';
}
