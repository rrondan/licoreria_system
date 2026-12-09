import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/di/injection.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/presentation/bloc/category_management_bloc.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/widgets.dart';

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
      child: const CategoryManagementPageBody(),
    );
  }
}

/// One 760 px column (ADR-0038): a short list edited in place. Creating is a
/// field at the top and renaming turns the row into a field — no dialogs
/// over the list she is editing.
class CategoryManagementPageBody extends StatelessWidget {
  const CategoryManagementPageBody({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<CategoryManagementBloc>();
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.go('/')),
        title: const Text(CatalogStrings.categoriesTitle),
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
          return Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: AppSpacing.narrowPageWidth,
              child: Padding(
                padding: AppSpacing.pagePadding,
                child: switch (state) {
                  CategoryManagementLoading() => const Center(
                    child: Text(CatalogStrings.loading),
                  ),
                  CategoryManagementReady(
                    :final categories,
                    :final productCounts,
                    :final errorMessage,
                  ) =>
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        CategoryCreateField(
                          onSubmitted: (name) => bloc.add(
                            CategoryManagementEvent.createRequested(name),
                          ),
                        ),
                        if (errorMessage != null) ...[
                          AppSpacing.verticalMd,
                          CatalogNotice(message: errorMessage, isError: true),
                        ],
                        AppSpacing.verticalXl,
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Expanded(
                              child: Text(
                                categories.length == 1
                                    ? CatalogStrings.categoryCountOne
                                    : AppStrings.replace(
                                        CatalogStrings.categoryCountMany,
                                        {'count': '${categories.length}'},
                                      ),
                                style: AppTextStyles.cardTitle,
                              ),
                            ),
                            const Text(
                              CatalogStrings.reorderCategoriesHint,
                              style: AppTextStyles.caption,
                            ),
                          ],
                        ),
                        AppSpacing.verticalSm,
                        Flexible(
                          child: categories.isEmpty
                              ? const Padding(
                                  padding: AppSpacing.paddingXl,
                                  child: Text(
                                    CatalogStrings.emptyCategories,
                                    style: AppTextStyles.bodySecondary,
                                  ),
                                )
                              : Material(
                                  color: AppColors.surface,
                                  clipBehavior: Clip.antiAlias,
                                  shape: const RoundedRectangleBorder(
                                    borderRadius: AppSpacing.borderRadiusLg,
                                    side: BorderSide(color: AppColors.border),
                                  ),
                                  child: ReorderableListView.builder(
                                    shrinkWrap: true,
                                    buildDefaultDragHandles: false,
                                    itemCount: categories.length,
                                    // onReorderItem, not the deprecated
                                    // onReorder: newIndex already accounts for
                                    // the removed item, so a plain insert is
                                    // correct with no off-by-one correction.
                                    onReorderItem: (oldIndex, newIndex) {
                                      final reordered = [...categories];
                                      final moved = reordered.removeAt(
                                        oldIndex,
                                      );
                                      reordered.insert(newIndex, moved);
                                      bloc.add(
                                        CategoryManagementEvent.reordered([
                                          for (final c in reordered) c.id,
                                        ]),
                                      );
                                    },
                                    itemBuilder: (context, index) {
                                      final category = categories[index];
                                      return Column(
                                        key: ValueKey(category.id),
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (index > 0) const Divider(),
                                          CategoryRow(
                                            category: category,
                                            index: index,
                                            productCount:
                                                productCounts[category.id] ??
                                                0,
                                            onRenamed: (name) => bloc.add(
                                              CategoryManagementEvent
                                                  .renameRequested(
                                                    category.id,
                                                    name,
                                                  ),
                                            ),
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                                ),
                        ),
                      ],
                    ),
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
