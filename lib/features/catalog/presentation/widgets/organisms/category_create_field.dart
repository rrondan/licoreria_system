import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';

/// "Nueva categoría" as a field at the top of the list rather than a dialog
/// (ADR-0038): she types the name and presses Enter, and the new category
/// appears below without anything opening or closing.
///
/// Clears itself after submitting. If the save fails, the page shows the
/// error and she types the name again — a category name is one word.
class CategoryCreateField extends StatefulWidget {
  const CategoryCreateField({required this.onSubmitted, super.key});

  final ValueChanged<String> onSubmitted;

  @override
  State<CategoryCreateField> createState() => _CategoryCreateFieldState();
}

class _CategoryCreateFieldState extends State<CategoryCreateField> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isEmpty) return;
    widget.onSubmitted(name);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            key: const ValueKey('category_create_name'),
            controller: _controller,
            decoration: const InputDecoration(
              labelText: CatalogStrings.newCategory,
              hintText: CatalogStrings.newCategoryHint,
            ),
            onSubmitted: (_) => _submit(),
          ),
        ),
        AppSpacing.horizontalMd,
        FilledButton(
          onPressed: _submit,
          child: const Text(CatalogStrings.saveCategory),
        ),
      ],
    );
  }
}
