part of 'catalog_bloc.dart';

/// Which slice of the catalog the table shows — the chips above it (ADR-0038).
///
/// **One at a time**, like the design draws them: a chip row reads as "show
/// me this", and two of them lit at once would need a second sentence to say
/// whether they combine. The search term is separate and always applies on
/// top.
@freezed
sealed class CatalogFilter with _$CatalogFilter {
  const factory CatalogFilter.all() = CatalogFilterAll;

  const factory CatalogFilter.category(String categoryId) =
      CatalogFilterCategory;

  /// BR-64: active products at or below their reorder level.
  const factory CatalogFilter.restock() = CatalogFilterRestock;

  /// Products she deactivated. They stay listed under "Todas" too, because
  /// reactivating one happens from this same screen.
  const factory CatalogFilter.inactive() = CatalogFilterInactive;

  /// BR-114: active products the assistant created that the administrator has
  /// not saved yet.
  const factory CatalogFilter.pendingReview() = CatalogFilterPendingReview;

  const CatalogFilter._();

  bool admits(ProductWithPackagings entry) => switch (this) {
    CatalogFilterAll() => true,
    CatalogFilterCategory(:final categoryId) =>
      entry.product.categoryId == categoryId,
    CatalogFilterRestock() => entry.product.needsRestock,
    CatalogFilterInactive() => !entry.product.isActive,
    CatalogFilterPendingReview() =>
      entry.product.isActive && entry.product.pendingReview,
  };
}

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
    @Default([]) List<Category> categories,
    @Default('') String searchTerm,
    @Default(CatalogFilter.all()) CatalogFilter filter,

    /// The row whose detail the side pane shows. A barcode lookup that finds a
    /// product selects it, so she does not have to find the row herself — which
    /// is the opposite of what scanning is for. `null` means "the first visible
    /// row" (see [selectedEntry]).
    @Default(null) String? selectedProductId,

    /// Set when a barcode lookup found nothing. Distinct from an empty filter
    /// result: "no product has this code" and "nothing matches what you typed" are
    /// different sentences and she should get the right one.
    @Default(null) String? notice,

    /// The barcode [notice] reports as not found, kept apart from the
    /// already-formatted message — BR-93: an unknown code opens quick add
    /// with it pre-filled, which needs the raw value, not the sentence built
    /// around it.
    @Default(null) String? notFoundBarcode,

    /// Set with the [notice] of a count or of a stock exit: what it says, so
    /// that it goes once the stock is something else (BR-65, BR-62).
    @Default(null) ({String productId, int units})? countedStock,

    /// A count or a stock exit is being recorded. Only its own answer ends
    /// it: the dialog that sent it waits for that.
    @Default(false) bool isSavingCount,

    /// Why the last count or stock exit was refused. Its dialog says it.
    @Default(null) String? countError,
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
    @Default([]) List<Category> categories,
    @Default('') String searchTerm,
    @Default(CatalogFilter.all()) CatalogFilter filter,
    @Default(null) String? selectedProductId,
    @Default(false) bool isSavingCount,
    @Default(null) String? countError,
  }) = CatalogFailure;

  const CatalogState._();

  /// Every product loaded, before any filter.
  List<ProductWithPackagings> get allProducts => switch (this) {
    CatalogLoading() => const [],
    CatalogReady(:final products) => products,
    CatalogFailure(:final products) => products,
  };

  List<Category> get allCategories => switch (this) {
    CatalogLoading() => const [],
    CatalogReady(:final categories) => categories,
    CatalogFailure(:final categories) => categories,
  };

  bool get isSavingCount => switch (this) {
    CatalogLoading() => false,
    CatalogReady(:final isSavingCount) => isSavingCount,
    CatalogFailure(:final isSavingCount) => isSavingCount,
  };

  String? get countError => switch (this) {
    CatalogLoading() => null,
    CatalogReady(:final countError) => countError,
    CatalogFailure(:final countError) => countError,
  };

  CatalogFilter get currentFilter => switch (this) {
    CatalogLoading() => const CatalogFilter.all(),
    CatalogReady(:final filter) => filter,
    CatalogFailure(:final filter) => filter,
  };

  String? get currentSelectedProductId => switch (this) {
    CatalogLoading() => null,
    CatalogReady(:final selectedProductId) => selectedProductId,
    CatalogFailure(:final selectedProductId) => selectedProductId,
  };

  /// The products the table should show: the chip's slice, then the search term.
  ///
  /// Derived rather than stored, so the filter and the catalog can never disagree.
  /// The term match is in the domain (`ProductWithPackagings.matches`), because
  /// "what counts as a match" is a business question (BR-08) and not a widget's.
  List<ProductWithPackagings> get visibleProducts => [
    for (final entry in allProducts)
      if (currentFilter.admits(entry) && entry.matches(currentSearchTerm))
        entry,
  ];

  /// The product the detail pane shows: the selected one while it is visible,
  /// otherwise the first visible row, so the pane is never empty while the
  /// table is not.
  ProductWithPackagings? get selectedEntry {
    final visible = visibleProducts;
    final id = currentSelectedProductId;
    return visible.where((entry) => entry.product.id == id).firstOrNull ??
        visible.firstOrNull;
  }

  /// How many products each chip would show, before the search term — the
  /// "· 4" on the chip is about the catalog, not about what she typed.
  int countFor(CatalogFilter filter) => allProducts.where(filter.admits).length;

  /// The category's name for the table's column. Empty when the category
  /// list has not arrived yet; the stream that delivers it is seconds behind
  /// at most, and a blank cell is truer than a guess.
  String categoryNameOf(String categoryId) =>
      allCategories
          .where((category) => category.id == categoryId)
          .firstOrNull
          ?.name ??
      '';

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
    final anyMatch = allProducts.any((entry) => entry.matches(term));
    return anyMatch ? null : term;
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
