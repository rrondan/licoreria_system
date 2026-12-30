import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging.dart';
import 'package:licoreria_system/features/catalog/domain/entities/packaging_type.dart';
import 'package:licoreria_system/features/catalog/domain/entities/product.dart';

part 'product_with_packagings.freezed.dart';

/// A product together with its packagings — the read model the catalog consumes.
///
/// **This is an aggregate, not a table**, and it is the one case in the catalog
/// where ADR-0023 rule 2 justifies a type of its own: it collapses two tables into
/// the shape the screen actually needs. Everywhere else the rule says the opposite —
/// no intermediate type when there is nothing to contribute — which is why
/// `Product` and `Packaging` are the row classes themselves.
///
/// Added to `docs/product/02-glossary.md` on 2026-08-15, when Phase 0 needed to name
/// it. Naming a domain concept without the glossary is what `CLAUDE.md` forbids, so
/// the entry came first.
///
/// Structural equality matters more here than anywhere: this is the element type of
/// the list that `BaseRepository.distinctList` compares. Freezed compares
/// `packagings` with a deep collection equality rather than by identity, which is
/// what makes the deduplication of ADR-0033 work at all.
@freezed
sealed class ProductWithPackagings with _$ProductWithPackagings {
  const factory ProductWithPackagings({
    required Product product,

    /// Live packagings only, ordered by factor so `Unidad` comes before
    /// `Jaba x12`. Never empty in practice — INV-02 requires a factor-1 packaging —
    /// but the type does not promise it, because Phase 0 reads data that Phase 1's
    /// write path does not yet protect.
    required List<Packaging> packagings,
  }) = _ProductWithPackagings;

  const ProductWithPackagings._();

  /// Whether this product matches a typed search term.
  ///
  /// **A local filter over the in-memory catalog** — BR-08. With 50 to 70 products
  /// there is no FTS index and no need for one, and the data model says so
  /// explicitly: the whole catalog fits in memory.
  ///
  /// Matches the product's name and any of its packagings' barcodes, because the
  /// shopkeeper types either. Accent- and case-insensitive: she is typing fast, at
  /// the counter, and `cusquena` has to find `Cusqueña`.
  bool matches(String term) {
    final needle = _normalize(term);
    if (needle.isEmpty) return true;
    if (_normalize(product.name).contains(needle)) return true;
    return packagings.any(
      (packaging) => (packaging.barcode ?? '').contains(needle),
    );
  }

  /// The packaging a scan without a choice would use — BR-05.
  ///
  /// Falls back to the factor-1 packaging when no default is marked, which INV-01's
  /// "at least one" half does not yet guarantee: that half needs code and is
  /// Phase 1. Until then the read path has to cope rather than crash.
  Packaging? get defaultPackaging {
    for (final packaging in packagings) {
      if (packaging.isDefault && packaging.isActive) return packaging;
    }
    for (final packaging in packagings) {
      if (packaging.factor == 1) return packaging;
    }
    return null;
  }

  /// The packs a count is typed in (BR-65), from the largest factor to the
  /// smallest: the active ones merchandise arrives in, less the loose unit.
  List<Packaging> get countablePacks =>
      packagings
          .where(
            (packaging) =>
                packaging.isActive &&
                packaging.factor > 1 &&
                packaging.type != PackagingType.sale,
          )
          .toList()
        ..sort((a, b) => b.factor.compareTo(a.factor));

  static String _normalize(String value) {
    var result = value.toLowerCase().trim();
    const replacements = {
      'á': 'a',
      'é': 'e',
      'í': 'i',
      'ó': 'o',
      'ú': 'u',
      'ü': 'u',
      'ñ': 'n',
    };
    for (final entry in replacements.entries) {
      result = result.replaceAll(entry.key, entry.value);
    }
    return result;
  }
}
