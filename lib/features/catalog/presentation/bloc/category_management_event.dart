part of 'category_management_bloc.dart';

@freezed
sealed class CategoryManagementEvent with _$CategoryManagementEvent {
  const factory CategoryManagementEvent.opened() = CategoryManagementOpened;

  const factory CategoryManagementEvent.categoriesUpdated(
    List<Category> categories,
  ) = CategoryManagementCategoriesUpdated;

  const factory CategoryManagementEvent.createRequested(String name) =
      CategoryManagementCreateRequested;

  const factory CategoryManagementEvent.renameRequested(
    String id,
    String name,
  ) = CategoryManagementRenameRequested;

  /// The complete new ordering, drag-and-drop already resolved to a list.
  const factory CategoryManagementEvent.reordered(List<String> orderedIds) =
      CategoryManagementReordered;
}
