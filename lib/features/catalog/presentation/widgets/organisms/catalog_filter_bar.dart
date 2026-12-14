import 'package:flutter/material.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/presentation/bloc/catalog_bloc.dart';
import 'package:licoreria_system/features/catalog/presentation/widgets/atoms.dart';

/// The chips above the catalog table: every category with its count, then the
/// three cross-cutting slices — what needs restocking (BR-64), what awaits
/// review (BR-114) and what is inactive (ADR-0038).
///
/// The counts are the catalog's, not the search's: "Cerveza · 4" says how many
/// beers the store carries, whatever she has typed.
class CatalogFilterBar extends StatelessWidget {
  const CatalogFilterBar({
    required this.state,
    required this.onSelected,
    super.key,
  });

  final CatalogState state;
  final ValueChanged<CatalogFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final current = state.currentFilter;

    Widget pill(String label, CatalogFilter filter, {bool isWarning = false}) =>
        FilterPill(
          label: AppStrings.replace(CatalogStrings.filterWithCount, {
            'label': label,
            'count': '${state.countFor(filter)}',
          }),
          isSelected: current == filter,
          isWarning: isWarning,
          onPressed: () => onSelected(filter),
        );

    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        pill(CatalogStrings.filterAll, const CatalogFilter.all()),
        for (final category in state.allCategories)
          pill(category.name, CatalogFilter.category(category.id)),
        const SizedBox(
          height: AppSpacing.xl,
          child: VerticalDivider(color: AppColors.borderStrong),
        ),
        pill(
          CatalogStrings.filterRestock,
          const CatalogFilter.restock(),
          isWarning: true,
        ),
        pill(
          CatalogStrings.filterPendingReview,
          const CatalogFilter.pendingReview(),
        ),
        pill(CatalogStrings.filterInactive, const CatalogFilter.inactive()),
      ],
    );
  }
}
