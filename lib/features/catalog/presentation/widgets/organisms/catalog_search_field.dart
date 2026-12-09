import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
/// catalog screen has no reason to be worse — which is also why the table
/// beside it is driven from here (ADR-0038): ↑ and ↓ move the selected row, and
/// Enter on an **empty** field opens it. Focus never has to leave the one
/// place the scanner types into.
///
/// The Enter hint sits inside the field, on the right, rather than on a line
/// of its own under it: the line it used to take is a table row.
class CatalogSearchField extends StatefulWidget {
  const CatalogSearchField({
    required this.onTermChanged,
    required this.onBarcodeSubmitted,
    required this.onCleared,
    required this.onSelectionMoved,
    required this.onSelectedOpened,
    super.key,
  });

  final ValueChanged<String> onTermChanged;
  final ValueChanged<String> onBarcodeSubmitted;
  final VoidCallback onCleared;

  /// −1 for ↑, +1 for ↓.
  final ValueChanged<int> onSelectionMoved;

  /// Enter with nothing typed: open the selected product.
  final VoidCallback onSelectedOpened;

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

  void _submit(String text) {
    if (text.trim().isEmpty) {
      widget.onSelectedOpened();
    } else {
      widget.onBarcodeSubmitted(text);
    }
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
            widget.onSelectionMoved(-1),
        const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
            widget.onSelectionMoved(1),
      },
      child: TextField(
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(
          hintText: CatalogStrings.searchHint,
          prefixIcon: const Icon(Icons.search),
          suffixIcon: ValueListenableBuilder<TextEditingValue>(
            valueListenable: _controller,
            builder: (context, value, child) => value.text.isEmpty
                ? const Padding(
                    padding: AppSpacing.horizontalPaddingLg,
                    child: Align(
                      alignment: Alignment.centerRight,
                      widthFactor: 1,
                      child: Text(
                        CatalogStrings.barcodeHint,
                        style: AppTextStyles.caption,
                      ),
                    ),
                  )
                : IconButton(
                    tooltip: CatalogStrings.clearSearch,
                    onPressed: _clear,
                    icon: const Icon(Icons.close),
                  ),
          ),
        ),
        style: AppTextStyles.input,
        onChanged: widget.onTermChanged,
        onSubmitted: _submit,
      ),
    );
  }
}
