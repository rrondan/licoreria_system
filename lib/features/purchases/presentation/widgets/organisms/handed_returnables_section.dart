import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/forms/text_limits.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';
import 'package:licoreria_system/features/purchases/presentation/bloc/purchase_bloc.dart';
import 'package:licoreria_system/features/purchases/presentation/forms/purchase_labels.dart';

/// "Envases entregados al proveedor" — BR-32, BR-33: one row per returnable
/// the lines carry, with how many arrived and how many empties she handed to
/// the supplier.
///
/// Each count follows "Llegaron" until she types in it. A count over it is
/// refused under its field from the first "Registrar compra" on (ADR-0039); a
/// count over the stock only warns, as she types (BR-23).
///
/// Keys, as the sale's exchange: focusing a count selects it, so the number
/// she types replaces it; **Enter** goes to the next count, and from the last
/// back to the search field. "Entregué todos" and "No entregué ninguno" are out
/// of the Tab order: typing the number does what they do. At most three rows
/// are shown, and the rest scroll (ADR-0038).
class HandedReturnablesSection extends StatefulWidget {
  const HandedReturnablesSection({
    required this.rows,
    required this.enabled,
    required this.onCountChanged,
    required this.onAllHanded,
    required this.onNoneHanded,
    required this.onLastSubmitted,
    super.key,
  });

  final List<HandedReturnableRow> rows;

  /// False while the purchase records: nothing here changes then.
  final bool enabled;

  /// A count typed: the returnable's product id, and the text as typed.
  final void Function(String returnableProductId, String text) onCountChanged;
  final VoidCallback onAllHanded;
  final VoidCallback onNoneHanded;

  /// Enter in the last count: back to the search field for the next scan.
  final VoidCallback onLastSubmitted;

  @override
  State<HandedReturnablesSection> createState() =>
      _HandedReturnablesSectionState();
}

class _HandedReturnablesSectionState extends State<HandedReturnablesSection> {
  /// How many rows are shown before the rest scroll (ADR-0038).
  static const int _rowsShown = 3;

  /// One per returnable shown, kept while its row is.
  final Map<String, FocusNode> _focus = {};

  @override
  void didUpdateWidget(HandedReturnablesSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    final shown = {for (final row in widget.rows) row.productId};
    _focus.removeWhere((id, node) {
      if (shown.contains(id)) return false;
      node.dispose();
      return true;
    });
  }

  @override
  void dispose() {
    for (final node in _focus.values) {
      node.dispose();
    }
    super.dispose();
  }

  FocusNode _focusOf(String productId) =>
      _focus.putIfAbsent(productId, FocusNode.new);

  void _next(int index) {
    final rows = widget.rows;
    if (index + 1 < rows.length) {
      _focusOf(rows[index + 1].productId).requestFocus();
    } else {
      widget.onLastSubmitted();
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = widget.rows;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.xs,
      children: [
        Row(
          spacing: AppSpacing.sm,
          children: [
            const Expanded(
              child: Text(
                PurchasesStrings.handedTitle,
                style: AppTextStyles.sectionTitle,
              ),
            ),
            _ChoiceButton(
              label: PurchasesStrings.handedAll,
              onPressed: widget.enabled ? widget.onAllHanded : null,
            ),
            _ChoiceButton(
              label: PurchasesStrings.handedNone,
              onPressed: widget.enabled ? widget.onNoneHanded : null,
            ),
          ],
        ),
        const Text(
          PurchasesStrings.handedSubtitle,
          style: AppTextStyles.bodySecondary,
        ),
        // Up to three rows are read whole, the warnings under them included;
        // past three, three rows' height, and the rest scroll.
        ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: rows.length > _rowsShown
                ? AppSpacing.handedRowsMaxHeight
                : double.infinity,
          ),
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final (index, row) in rows.indexed)
                _HandedRow(
                  key: ValueKey(row.productId),
                  row: row,
                  focusNode: _focusOf(row.productId),
                  enabled: widget.enabled,
                  onChanged: (text) =>
                      widget.onCountChanged(row.productId, text),
                  onSubmitted: () => _next(index),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One returnable: its name, "Llegaron", and its "Entregados".
class _HandedRow extends StatefulWidget {
  const _HandedRow({
    required this.row,
    required this.focusNode,
    required this.enabled,
    required this.onChanged,
    required this.onSubmitted,
    super.key,
  });

  final HandedReturnableRow row;
  final FocusNode focusNode;
  final bool enabled;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmitted;

  @override
  State<_HandedRow> createState() => _HandedRowState();
}

class _HandedRowState extends State<_HandedRow> {
  late final _count = TextEditingController(text: widget.row.text);

  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_selectOnFocus);
  }

  @override
  void didUpdateWidget(_HandedRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode.removeListener(_selectOnFocus);
      widget.focusNode.addListener(_selectOnFocus);
    }
    // Following "Llegaron", or set by the two buttons: the field shows it.
    final text = widget.row.text;
    if (_count.text != text) {
      _count.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }
  }

  /// Focusing a count selects it, so the number she types replaces it.
  void _selectOnFocus() {
    if (!widget.focusNode.hasFocus) return;
    _count.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _count.text.length,
    );
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_selectOnFocus);
    _count.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final row = widget.row;
    // The refusal replaces the warning while both apply. Either takes one line
    // under the whole row, ending under the field: as the field's own helper
    // it wrapped to three lines, and squeezed the lines above.
    final message = row.error ?? row.warning;
    return Padding(
      padding: AppSpacing.verticalPaddingSm,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _fields(row),
          if (message != null)
            Text(
              message,
              textAlign: TextAlign.end,
              style: AppTextStyles.caption.copyWith(
                color: row.error != null ? AppColors.danger : AppColors.warning,
              ),
            ),
        ],
      ),
    );
  }

  Widget _fields(HandedReturnableRow row) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.md,
    children: [
      Expanded(
        child: Padding(
          padding: AppSpacing.verticalPaddingMd,
          child: Text(
            row.name,
            style: AppTextStyles.bodyStrong.copyWith(
              color: AppColors.returnable,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
      Padding(
        padding: AppSpacing.verticalPaddingMd,
        child: Text(
          PurchaseLabels.handedCarried(row.carried),
          style: AppTextStyles.bodySecondary,
        ),
      ),
      SizedBox(
        width: AppSpacing.purchasePacksWidth,
        child: TextFormField(
          controller: _count,
          focusNode: widget.focusNode,
          enabled: widget.enabled,
          inputFormatters: TextLimits.returnableCount,
          keyboardType: TextInputType.number,
          // Enter goes on to the next count, asked for here as the line's
          // packs do: TextInputAction.next alone left the keyboard nowhere
          // on Windows.
          textInputAction: TextInputAction.next,
          onFieldSubmitted: (_) => widget.onSubmitted(),
          // Without it, Enter would also move or drop the focus.
          onEditingComplete: () {},
          decoration: InputDecoration(
            labelText: PurchasesStrings.handedCount,
            // The border turns red; the text is under the row.
            error: row.error == null ? null : const SizedBox.shrink(),
          ),
          onChanged: widget.onChanged,
        ),
      ),
    ],
  );
}

/// A compact button of the title row, out of the Tab order, as the sale's
/// exchange keeps its own.
class _ChoiceButton extends StatelessWidget {
  const _ChoiceButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return ExcludeFocus(
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
        child: Text(label),
      ),
    );
  }
}
