part of 'catalog_bloc.dart';

/// What the screen is — ADR-0002, rule 1.
///
/// A **sealed union**, never a bag of booleans. `isLoading` + `hasError` + `data`
/// permits combinations that cannot happen and forces every widget to guess which
/// one it is looking at; at a register that class of ambiguity is what charges twice.
///
/// The UI consumes this with an **exhaustive switch** (rule 2). `.when(...)` and
/// `.maybeWhen(...)` are forbidden there because they hide the addition of a variant
/// — six pages in the reference project used them, disabling exhaustiveness exactly
/// where it mattered most.
@freezed
sealed class CatalogState with _$CatalogState {
  /// Before the first emission. Not an error and not an empty catalog: telling
  /// those three apart is most of what this union is for.
  const factory CatalogState.loading() = CatalogLoading;

  /// The catalog is on screen.
  const factory CatalogState.ready({
    required List<ProductWithPackagings> products,
    @Default('') String searchTerm,

    /// Set when a barcode lookup found something, so the row can be highlighted.
    /// Cleared by any subsequent search.
    @Default(null) String? highlightedProductId,

    /// Set when a barcode lookup found nothing. Distinct from an empty filter
    /// result: "no product has this code" and "nothing matches what you typed" are
    /// different sentences and she should get the right one.
    @Default(null) String? notice,

    /// The barcode [notice] reports as not found, kept apart from the
    /// already-formatted message — BR-93: an unknown code opens quick add
    /// with it pre-filled, which needs the raw value, not the sentence built
    /// around it.
    @Default(null) String? notFoundBarcode,
  }) = CatalogReady;

  /// Something failed, **and the screen keeps what it had** — rule 5.
  ///
  /// This is the pattern worth copying from the reference project, which is
  /// otherwise the source of the failures these ADRs correct: its error state
  /// carried the previous items so a transient failure showed a notice without
  /// emptying the screen. At a counter with customers waiting, a screen that blanks
  /// is worse than a screen with a warning on it.
  const factory CatalogState.failure({
    required String message,
    required List<ProductWithPackagings> products,
    @Default('') String searchTerm,
  }) = CatalogFailure;

  const CatalogState._();

  /// The products the list should show, filtered by the current search term.
  ///
  /// Derived rather than stored, so the filter and the catalog can never disagree.
  /// The filter itself is in the domain (`ProductWithPackagings.matches`), because
  /// "what counts as a match" is a business question (BR-08) and not a widget's.
  List<ProductWithPackagings> get visibleProducts => switch (this) {
    CatalogLoading() => const [],
    CatalogReady(:final products, :final searchTerm) =>
      products.where((product) => product.matches(searchTerm)).toList(),
    CatalogFailure(:final products, :final searchTerm) =>
      products.where((product) => product.matches(searchTerm)).toList(),
  };

  /// What the user typed, so the field can be repopulated after a rebuild.
  String get currentSearchTerm => switch (this) {
    CatalogLoading() => '',
    CatalogReady(:final searchTerm) => searchTerm,
    CatalogFailure(:final searchTerm) => searchTerm,
  };

  /// The typed term, when it looks like a barcode nobody has — so the screen can
  /// offer BR-93's "create the product with this code" **without Enter**.
  ///
  /// The scanner sends Enter on its own; a code typed by hand often does not,
  /// and then all she got was the name-filter sentence, a dead end (first
  /// Windows walkthrough, 2026-12-08). Digits only and at least 8 of them —
  /// EAN-8 is the shortest retail code, and the same floor BR-92 uses to tell a
  /// scan from typing — so a short number or a name never triggers it. The
  /// filter already searches every packaging's barcode (`matches`), so an empty
  /// result means no listed packaging carries it; anything subtler (a
  /// deactivated owner, BR-04) is the quick-add use case's to resolve, exactly
  /// as on the Enter path.
  ///
  /// `null` after an Enter lookup: that clears the term and sets [notice],
  /// which already carries the same action.
  String? get creatableBarcode {
    if (this is! CatalogReady) return null;
    final term = currentSearchTerm.trim();
    if (!_barcodeShape.hasMatch(term)) return null;
    return visibleProducts.isEmpty ? term : null;
  }

  static final RegExp _barcodeShape = RegExp(r'^\d{8,}$');

  /// Whether the catalog itself is empty, as opposed to the filter excluding
  /// everything. The two need different sentences: one says the catalog has not
  /// been loaded yet, the other says to try another word.
  bool get isCatalogEmpty => switch (this) {
    CatalogLoading() => false,
    CatalogReady(:final products) => products.isEmpty,
    CatalogFailure(:final products) => products.isEmpty,
  };
}
