import 'package:flutter/material.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/domain/entities/category.dart';

/// One category in the reorderable list: handle, name, how many products it
/// holds, and "Renombrar", which turns the row itself into the field
/// (ADR-0038) instead of opening a dialog over the list she is looking at.
///
/// [index] is the row's position, which the drag handle needs to tell the
/// list what is being dragged.
class CategoryRow extends StatefulWidget {
  const CategoryRow({
    required this.category,
    required this.index,
    required this.productCount,
    required this.onRenamed,
    super.key,
  });

  final Category category;
  final int index;
  final int productCount;

  /// Called only with a trimmed, non-empty name that differs from the
  /// current one.
  final ValueChanged<String> onRenamed;

  @override
  State<CategoryRow> createState() => _CategoryRowState();
}

class _CategoryRowState extends State<CategoryRow> {
  TextEditingController? _editing;

  @override
  void dispose() {
    _editing?.dispose();
    super.dispose();
  }

  void _startEditing() => setState(() {
    _editing = TextEditingController(text: widget.category.name);
  });

  void _stopEditing() => setState(() {
    _editing?.dispose();
    _editing = null;
  });

  void _save() {
    final name = _editing?.text.trim() ?? '';
    if (name.isNotEmpty && name != widget.category.name) {
      widget.onRenamed(name);
    }
    _stopEditing();
  }

  @override
  Widget build(BuildContext context) {
    final editing = _editing;

    return Container(
      constraints: const BoxConstraints(minHeight: AppSpacing.listItemHeight),
      color: editing == null ? null : AppColors.selectedSurface,
      padding: AppSpacing.horizontalPaddingLg,
      child: Row(
        children: [
          ReorderableDragStartListener(
            index: widget.index,
            child: const MouseRegion(
              cursor: SystemMouseCursors.grab,
              child: Icon(Icons.drag_indicator, color: AppColors.textMuted),
            ),
          ),
          AppSpacing.horizontalMd,
          if (editing == null) ...[
            Expanded(
              child: Text(
                widget.category.name,
                style: AppTextStyles.bodyStrong,
              ),
            ),
            Text(
              widget.productCount == 1
                  ? CatalogStrings.productCountOne
                  : AppStrings.replace(CatalogStrings.productCountMany, {
                      'count': '${widget.productCount}',
                    }),
              style: AppTextStyles.bodySecondary,
            ),
            AppSpacing.horizontalLg,
            OutlinedButton(
              onPressed: _startEditing,
              child: const Text(CatalogStrings.renameCategory),
            ),
          ] else ...[
            Expanded(
              child: TextField(
                controller: editing,
                autofocus: true,
                decoration: const InputDecoration(
                  isDense: true,
                  labelText: CatalogStrings.categoryNameLabel,
                ),
                onSubmitted: (_) => _save(),
              ),
            ),
            AppSpacing.horizontalMd,
            OutlinedButton(
              onPressed: _stopEditing,
              child: const Text(AppStrings.cancel),
            ),
            AppSpacing.horizontalSm,
            FilledButton(
              onPressed: _save,
              child: const Text(CatalogStrings.saveCategory),
            ),
          ],
        ],
      ),
    );
  }
}
