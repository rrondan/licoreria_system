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

    /// Bumped on every successful save — the page's `BlocListener` compares
    /// it between consecutive states the same way `QuickAddBloc.saveToken`
    /// does.
    @Default(0) int saveToken,
  }) = ProductFormReady;

  const ProductFormState._();

  /// The packaging INV-02 requires and this form will not let her remove or
  /// re-factor — first in the list and marked base, per the 2026-08-16
  /// decision.
  Packaging? get basePackaging => switch (this) {
    ProductFormLoading() => null,
    ProductFormReady(:final packagings) =>
      packagings.where((p) => p.factor == 1).firstOrNull,
  };
}
