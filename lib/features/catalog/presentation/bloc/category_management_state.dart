part of 'category_management_bloc.dart';

@freezed
sealed class CategoryManagementState with _$CategoryManagementState {
  const factory CategoryManagementState.loading() = CategoryManagementLoading;

  const factory CategoryManagementState.ready({
    required List<Category> categories,

    /// Products per category id, for the "N productos" on each row
    /// (ADR-0038) — so she sees what a rename will touch. Inactive products
    /// count: they are still filed under the category.
    @Default(<String, int>{}) Map<String, int> productCounts,
    String? errorMessage,

    /// Bumped on every successful create or rename, the same `saveToken`
    /// mechanism `QuickAddBloc` and `ProductFormBloc` use: the page compares
    /// it between consecutive states to show a confirmation once, without a
    /// transient state variant.
    @Default(0) int saveToken,
  }) = CategoryManagementReady;
}
