part of 'product_form_bloc.dart';

@freezed
sealed class ProductFormState with _$ProductFormState {
  const factory ProductFormState.loading() = ProductFormLoading;

  const factory ProductFormState.ready({
    required Product product,
    required List<Packaging> packagings,
    required Map<String, List<PackagingReturnable>>
    returnableLinksByPackagingId,

    /// Live returnable products, for the packaging dialog's "which envase"
    /// picker.
    required List<Product> returnableProducts,
    required List<Category> categories,
    @Default(false) bool isSaving,
    String? errorMessage,

    /// Set when she saves the product un-flagged as returnable while other
    /// packagings still link it: those packagings, grouped by product. The
    /// page asks her to confirm; nothing is saved until
    /// [ProductFormUnlinkConfirmed]. `null` the rest of the time (D6.1).
    List<ProductWithPackagings>? packagingsToUnlink,

    /// Bumped on every successful save — the page's `BlocListener` compares
    /// it between consecutive states the same way `QuickAddBloc.saveToken`
    /// does.
    @Default(0) int saveToken,

    /// What the form loaded, or last saved: what leaving would go back to.
    /// `null` only in a state built by hand, which then has nothing to lose.
    ProductWithPackagings? stored,

    /// The returnable links [stored] had, by packaging id.
    @Default({}) Map<String, List<PackagingReturnable>> storedLinks,
  }) = ProductFormReady;

  /// The form could not load what it needs to be safe to edit — today, the
  /// stored returnable links. **No draft is offered**: saving a draft that
  /// started without them would replace them with nothing (PR #1 review,
  /// 2026-12-08). [message] is already resolved for the UI (ADR-0002 rule 6).
  const factory ProductFormState.failure({required String message}) =
      ProductFormFailure;

  const ProductFormState._();

  /// Whether leaving now drops something she changed (D45.3): a field of the
  /// product, a packaging, or its returnable links.
  ///
  /// A packaging the dialog returned unchanged does not count: the dialog
  /// stamps its `updatedAt` on every return, and gives a packaging with no
  /// links an empty list where the stored map has no entry. Nor does the order:
  /// the draft keeps a new packaging last, and the catalog lists by factor.
  bool get hasUnsavedChanges {
    final ready = this;
    if (ready is! ProductFormReady) return false;
    final stored = ready.stored;
    if (stored == null) return false;
    return ready.product != stored.product ||
        !_equality.equals(
          _unstamped(ready.packagings),
          _unstamped(stored.packagings),
        ) ||
        !_sameLinks(ready.returnableLinksByPackagingId, ready.storedLinks);
  }

  static const _equality = DeepCollectionEquality();

  static Map<String, Packaging> _unstamped(List<Packaging> packagings) => {
    for (final packaging in packagings)
      packaging.id: packaging.copyWith(updatedAt: 0),
  };

  static bool _sameLinks(
    Map<String, List<PackagingReturnable>> draft,
    Map<String, List<PackagingReturnable>> stored,
  ) {
    Map<String, List<PackagingReturnable>> nonEmpty(
      Map<String, List<PackagingReturnable>> links,
    ) => {
      for (final entry in links.entries)
        if (entry.value.isNotEmpty) entry.key: entry.value,
    };
    final a = nonEmpty(draft);
    final b = nonEmpty(stored);
    return a.length == b.length &&
        a.entries.every((entry) => _equality.equals(entry.value, b[entry.key]));
  }

  /// The packaging INV-02 requires and this form will not let her remove or
  /// re-factor — first in the list and marked base, per the 2026-08-16
  /// decision.
  Packaging? get basePackaging => switch (this) {
    ProductFormLoading() || ProductFormFailure() => null,
    ProductFormReady(:final packagings) =>
      packagings.where((p) => p.factor == 1).firstOrNull,
  };
}
