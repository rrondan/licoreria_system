import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/di/injection.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/category.dart';
import 'package:licoreria_system/features/catalog/presentation/bloc/category_management_bloc.dart';

/// Category management — create, rename, reorder. No delete (2026-08-16
/// decision, `docs/plan/status.md`): categories are catalog structure, not
/// data the shopkeeper churns through.
class CategoryManagementPage extends StatelessWidget {
  const CategoryManagementPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<CategoryManagementBloc>()
        ..add(const CategoryManagementEvent.opened()),
      child: const _CategoryManagementPageBody(),
    );
  }
}

class _CategoryManagementPageBody extends StatelessWidget {
  const _CategoryManagementPageBody();

  Future<void> _promptNewCategory(BuildContext context) async {
    final bloc = context.read<CategoryManagementBloc>();
    final name = await _promptName(context, title: CatalogStrings.newCategory);
    if (name != null && name.trim().isNotEmpty) {
      bloc.add(CategoryManagementEvent.createRequested(name.trim()));
    }
  }

  Future<void> _promptRename(BuildContext context, Category category) async {
    final bloc = context.read<CategoryManagementBloc>();
    final name = await _promptName(
      context,
      title: CatalogStrings.renameCategory,
      initialValue: category.name,
    );
    if (name != null && name.trim().isNotEmpty && name.trim() != category.name) {
      bloc.add(CategoryManagementEvent.renameRequested(category.id, name.trim()));
    }
  }

  Future<String?> _promptName(
    BuildContext context, {
    required String title,
    String initialValue = '',
  }) {
    final controller = TextEditingController(text: initialValue);
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: CatalogStrings.categoryNameLabel,
          ),
          onSubmitted: (value) => Navigator.of(context).pop(value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: const Text(CatalogStrings.saveCategory),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(CatalogStrings.categoriesTitle),
        actions: [
          IconButton(
            tooltip: CatalogStrings.newCategory,
            icon: const Icon(Icons.add),
            onPressed: () => _promptNewCategory(context),
          ),
        ],
      ),
      body: BlocConsumer<CategoryManagementBloc, CategoryManagementState>(
        listenWhen: (previous, current) =>
            current is CategoryManagementReady &&
            previous is CategoryManagementReady &&
            current.saveToken != previous.saveToken,
        listener: (context, state) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text(CatalogStrings.categorySaved)),
          );
        },
        builder: (context, state) {
          return switch (state) {
            CategoryManagementLoading() => const Center(
              child: Text(CatalogStrings.loading),
            ),
            CategoryManagementReady(:final categories, :final errorMessage) =>
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (errorMessage != null)
                    Padding(
                      padding: AppSpacing.pagePadding,
                      child: Text(
                        errorMessage,
                        style: AppTextStyles.error,
                      ),
                    ),
                  Padding(
                    padding: AppSpacing.pagePadding,
                    child: Text(
                      CatalogStrings.reorderCategoriesHint,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  Expanded(
                    child: categories.isEmpty
                        ? const Center(
                            child: Text(CatalogStrings.emptyCategories),
                          )
                        : ReorderableListView.builder(
                            padding: AppSpacing.pagePadding,
                            itemCount: categories.length,
                            // onReorderItem, not the deprecated onReorder:
                            // newIndex already accounts for the removed item,
                            // so a plain insert is correct with no off-by-one
                            // correction.
                            onReorderItem: (oldIndex, newIndex) {
                              final reordered = [...categories];
                              final moved = reordered.removeAt(oldIndex);
                              reordered.insert(newIndex, moved);
                              context.read<CategoryManagementBloc>().add(
                                CategoryManagementEvent.reordered(
                                  [for (final c in reordered) c.id],
                                ),
                              );
                            },
                            itemBuilder: (context, index) {
                              final category = categories[index];
                              return ListTile(
                                key: ValueKey(category.id),
                                leading: const Icon(Icons.drag_handle),
                                title: Text(category.name),
                                trailing: IconButton(
                                  tooltip: CatalogStrings.renameCategory,
                                  icon: const Icon(Icons.edit_outlined),
                                  onPressed: () =>
                                      _promptRename(context, category),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
          };
        },
      ),
    );
  }
}
