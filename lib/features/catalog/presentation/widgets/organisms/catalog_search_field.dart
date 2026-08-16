import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/features/catalog/constants/catalog_strings.dart';

/// The single input the catalog screen has, and it does two jobs.
///
/// Typing filters the loaded catalog in memory (BR-08). **Enter looks the text up as
/// an exact barcode**, which is also what the scanner does — it types the code and
/// presses Enter (BR-92). One field, because the shopkeeper should not have to
/// choose which box to aim at with a customer waiting.
///
/// Autofocused on purpose. The sales screen is operable without a mouse, and the
/// catalog screen has no reason to be worse.
class CatalogSearchField extends StatefulWidget {
  const CatalogSearchField({
    required this.onTermChanged,
    required this.onBarcodeSubmitted,
    required this.onCleared,
    super.key,
  });

  final ValueChanged<String> onTermChanged;
  final ValueChanged<String> onBarcodeSubmitted;
  final VoidCallback onCleared;

  @override
  State<CatalogSearchField> createState() => _CatalogSearchFieldState();
}

class _CatalogSearchFieldState extends State<CatalogSearchField> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _clear() {
    _controller.clear();
    widget.onCleared();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _controller,
          autofocus: true,
          decoration: InputDecoration(
            labelText: CatalogStrings.searchLabel,
            hintText: CatalogStrings.searchHint,
            prefixIcon: const Icon(Icons.search),
            suffixIcon: ValueListenableBuilder<TextEditingValue>(
              valueListenable: _controller,
              builder: (context, value, child) => value.text.isEmpty
                  ? const SizedBox.shrink()
                  : IconButton(
                      tooltip: CatalogStrings.clearSearch,
                      onPressed: _clear,
                      icon: const Icon(Icons.close),
                    ),
            ),
          ),
          style: AppTextStyles.input,
          onChanged: widget.onTermChanged,
          onSubmitted: widget.onBarcodeSubmitted,
        ),
        AppSpacing.verticalXxs,
        const Text(CatalogStrings.barcodeHint, style: AppTextStyles.caption),
      ],
    );
  }
}
