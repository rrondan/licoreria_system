import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';
import 'package:licoreria_system/features/purchases/domain/entities/supplier.dart';
import 'package:licoreria_system/features/purchases/presentation/forms/purchase_labels.dart';

/// "Proveedor" on the purchase being written — BR-127: "Sin proveedor" first,
/// then [suppliers] as they come, alphabetically. "Nuevo proveedor" beside it
/// for whoever may register one.
///
/// It takes no keyboard on its own: the search keeps it when the tab opens,
/// and the picker is reached with Tab (BR-92). Choosing leaves the keyboard
/// on it.
class SupplierPicker extends StatefulWidget {
  const SupplierPicker({
    required this.suppliers,
    required this.supplier,
    required this.failed,
    required this.onChosen,
    required this.mayCreate,
    required this.onCreate,
    super.key,
  });

  final List<Supplier> suppliers;

  /// The one chosen, or null for "Sin proveedor".
  final Supplier? supplier;

  /// The suppliers could not be read: only "Sin proveedor", and the reason.
  final bool failed;

  /// Null disables the picker, while the purchase is being recorded.
  final ValueChanged<String?>? onChosen;

  /// Whether "Nuevo proveedor" shows at all (BR-113).
  final bool mayCreate;

  /// Null disables "Nuevo proveedor".
  final VoidCallback? onCreate;

  @override
  State<SupplierPicker> createState() => _SupplierPickerState();
}

class _SupplierPickerState extends State<SupplierPicker> {
  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chosen = widget.supplier;
    return Row(
      spacing: AppSpacing.sm,
      children: [
        const Text(PurchasesStrings.supplier, style: AppTextStyles.label),
        SizedBox(
          width: AppSpacing.purchaseSupplierWidth,
          // The same focus border as the line's packaging picker, so she sees
          // where the keyboard is (ADR-0038).
          child: Focus(
            canRequestFocus: false,
            skipTraversal: true,
            child: Builder(
              builder: (context) => InputDecorator(
                isFocused: Focus.of(context).hasFocus,
                // As tall as the document row's number field (ADR-0038).
                decoration: const InputDecoration(
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String?>(
                    focusNode: _focus,
                    value: chosen?.id,
                    isDense: true,
                    isExpanded: true,
                    items: [
                      const DropdownMenuItem<String?>(
                        child: Text(PurchasesStrings.noSupplier),
                      ),
                      // A supplier just registered is chosen before the list
                      // holds it: a value missing from the items would throw.
                      if (chosen != null &&
                          !widget.suppliers.any((s) => s.id == chosen.id))
                        _item(chosen),
                      for (final supplier in widget.suppliers) _item(supplier),
                    ],
                    onChanged: widget.onChosen,
                  ),
                ),
              ),
            ),
          ),
        ),
        if (widget.mayCreate)
          OutlinedButton.icon(
            onPressed: widget.onCreate,
            // Compact, so the row is no taller than the document's.
            style: OutlinedButton.styleFrom(
              visualDensity: VisualDensity.compact,
            ),
            icon: const Icon(Icons.add),
            label: const Text(PurchasesStrings.newSupplier),
          ),
        if (widget.failed)
          const Flexible(
            child: Text(
              PurchasesStrings.suppliersLoadFailed,
              style: AppTextStyles.error,
            ),
          ),
      ],
    );
  }

  static DropdownMenuItem<String?> _item(Supplier supplier) =>
      DropdownMenuItem<String?>(
        value: supplier.id,
        child: Text(
          PurchaseLabels.supplierChoice(supplier),
          overflow: TextOverflow.ellipsis,
        ),
      );
}
