import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/forms/text_limits.dart';
import 'package:licoreria_system/core/design_system/forms/validated_submit.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';
import 'package:licoreria_system/features/catalog/presentation/forms/catalog_field_validators.dart';

/// "Nueva categoría" as a field at the top of the list rather than a dialog
/// (ADR-0038): she types the name and presses Enter, and the new category
/// appears below without anything opening or closing.
///
/// Clears itself after submitting. If the save fails, the page shows the
/// error and she types the name again — a category name is one word. A blank
/// name is written under the field (ADR-0039); it used to be ignored silently.
class CategoryCreateField extends StatefulWidget {
  const CategoryCreateField({required this.onSubmitted, super.key});

  final ValueChanged<String> onSubmitted;

  @override
  State<CategoryCreateField> createState() => _CategoryCreateFieldState();
}

class _CategoryCreateFieldState extends State<CategoryCreateField> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validateAndFocusFirstError()) return;
    widget.onSubmitted(_controller.text.trim());
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteractionIfError,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: TextFormField(
              key: const ValueKey('category_create_name'),
              controller: _controller,
              maxLength: TextLimits.name,
              buildCounter: TextLimits.counter,
              decoration: const InputDecoration(
                labelText: CatalogStrings.newCategory,
                hintText: CatalogStrings.newCategoryHint,
              ),
              validator: CatalogFieldValidators.categoryName,
              onFieldSubmitted: (_) => _submit(),
            ),
          ),
          AppSpacing.horizontalMd,
          FilledButton(
            onPressed: _submit,
            child: const Text(CatalogStrings.saveCategory),
          ),
        ],
      ),
    );
  }
}
