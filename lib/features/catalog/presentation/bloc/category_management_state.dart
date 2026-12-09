part of 'category_management_bloc.dart';

@freezed
sealed class CategoryManagementState with _$CategoryManagementState {
  const factory CategoryManagementState.loading() = CategoryManagementLoading;

  const factory CategoryManagementState.ready({
    required List<Category> categories,
    String? errorMessage,

    /// Bumped on every successful create or rename, the same `saveToken`
    /// mechanism `QuickAddBloc` and `ProductFormBloc` use: the page compares
    /// it between consecutive states to show a confirmation once, without a
    /// transient state variant.
    @Default(0) int saveToken,
  }) = CategoryManagementReady;
}
