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

  /// Whether the catalog itself is empty, as opposed to the filter excluding
  /// everything. The two need different sentences: one says the catalog has not
  /// been loaded yet, the other says to try another word.
  bool get isCatalogEmpty => switch (this) {
    CatalogLoading() => false,
    CatalogReady(:final products) => products.isEmpty,
    CatalogFailure(:final products) => products.isEmpty,
  };
}
