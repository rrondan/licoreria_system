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
  }) = ProductFormReady;

  /// The form could not load what it needs to be safe to edit — today, the
  /// stored returnable links. **No draft is offered**: saving a draft that
  /// started without them would replace them with nothing (PR #1 review,
  /// 2026-12-08). [message] is already resolved for the UI (ADR-0002 rule 6).
  const factory ProductFormState.failure({required String message}) =
      ProductFormFailure;

  const ProductFormState._();

  /// The packaging INV-02 requires and this form will not let her remove or
  /// re-factor — first in the list and marked base, per the 2026-08-16
  /// decision.
  Packaging? get basePackaging => switch (this) {
    ProductFormLoading() || ProductFormFailure() => null,
    ProductFormReady(:final packagings) =>
      packagings.where((p) => p.factor == 1).firstOrNull,
  };
}
