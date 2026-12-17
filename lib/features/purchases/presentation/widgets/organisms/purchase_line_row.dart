import 'package:flutter/material.dart';
import 'package:licoreria_system/core/design_system/forms/text_limits.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/widgets/amount_field.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';
import 'package:licoreria_system/features/purchases/domain/entities/price_under_cost.dart';
import 'package:licoreria_system/features/purchases/presentation/bloc/purchase_bloc.dart';
import 'package:licoreria_system/features/purchases/presentation/forms/purchase_labels.dart';
import 'package:licoreria_system/features/purchases/presentation/forms/purchase_line_input.dart';
import 'package:licoreria_system/features/purchases/presentation/widgets/atoms.dart';
import 'package:licoreria_system/features/purchases/presentation/widgets/molecules.dart';

/// One line of the purchase — F5 step 2: the packaging it came in, how many
/// packs, the cost of one pack, and what follows from them as she types.
///
/// Each field shows its error under it once she has tried to record, and
/// follows what she types from then on (ADR-0039).
class PurchaseLineRow extends StatefulWidget {
  const PurchaseLineRow({
    required this.line,
    required this.errors,
    required this.costAfter,
    required this.warnings,
    required this.focus,
    required this.onPackagingChosen,
    required this.onPacksChanged,
    required this.onCostChanged,
    required this.onRemoved,
    required this.onCostSubmitted,
    super.key,
  });

  final PurchaseLineInput line;
  final PurchaseLineErrors errors;

  /// The product's cost per unit after this purchase; null with no valid
  /// line of it (BR-61).
  final int? costAfter;
  final List<PriceUnderCost> warnings;

  /// Where the keyboard goes when this line was just added or found again.
  final LineFocus? focus;
  final ValueChanged<String> onPackagingChosen;
  final ValueChanged<String> onPacksChanged;
  final ValueChanged<String> onCostChanged;
  final VoidCallback onRemoved;

  /// Enter on the cost: the line is done, and the next scan can come.
  final VoidCallback onCostSubmitted;

  @override
  State<PurchaseLineRow> createState() => _PurchaseLineRowState();
}

class _PurchaseLineRowState extends State<PurchaseLineRow> {
  late final _packs = TextEditingController(text: widget.line.packsText);
  late final _cost = TextEditingController(text: widget.line.costText);
  final _packagingFocus = FocusNode();
  final _packsFocus = FocusNode();
  final _costFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _takeFocus(widget.focus);
  }

  @override
  void didUpdateWidget(PurchaseLineRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.focus != null && widget.focus != oldWidget.focus) {
      _takeFocus(widget.focus);
    }
  }

  void _takeFocus(LineFocus? focus) {
    if (focus == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      (focus.field == LineField.packs ? _packsFocus : _packagingFocus)
          .requestFocus();
    });
  }

  @override
  void dispose() {
    _packs.dispose();
    _cost.dispose();
    _packagingFocus.dispose();
    _packsFocus.dispose();
    _costFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final line = widget.line;
    final packaging = line.packaging;
    return Container(
      padding: AppSpacing.listRowPadding,
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.divider)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xs,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.md,
            children: [
              Expanded(child: LineProductName(name: line.product.name)),
              SizedBox(
                width: AppSpacing.purchasePackagingWidth,
                // The picker draws the theme's focus border, as the line's
                // text fields do, so she sees where the keyboard is
                // (ADR-0038). DropdownButtonFormField reads its focus the
                // same way.
                child: Focus(
                  canRequestFocus: false,
                  skipTraversal: true,
                  child: Builder(
                    builder: (context) => InputDecorator(
                      isFocused: Focus.of(context).hasFocus,
                      isEmpty: packaging == null,
                      decoration: InputDecoration(
                        labelText: PurchasesStrings.columnPackaging,
                        errorText: widget.errors.packaging,
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          focusNode: _packagingFocus,
                          value: packaging?.id,
                          isDense: true,
                          isExpanded: true,
                          items: [
                            // The one chosen stays listed even if the catalog
                            // stopped offering it: recording says why (BR-06).
                            if (packaging != null &&
                                !line.product.purchasePackagings.any(
                                  (p) => p.id == packaging.id,
                                ))
                              DropdownMenuItem(
                                value: packaging.id,
                                child: Text(
                                  PurchaseLabels.packagingChoice(packaging),
                                ),
                              ),
                            for (final choice
                                in line.product.purchasePackagings)
                              DropdownMenuItem(
                                value: choice.id,
                                child: Text(
                                  PurchaseLabels.packagingChoice(choice),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (id) {
                            if (id == null) return;
                            widget.onPackagingChosen(id);
                            // The packs are typed next, by mouse or keyboard
                            // choice alike. Asked after the frame, as the
                            // line's other moves are, so the closing list
                            // cannot hand the keyboard back to the picker.
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (mounted) _packsFocus.requestFocus();
                            });
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: AppSpacing.purchasePacksWidth,
                child: TextFormField(
                  controller: _packs,
                  focusNode: _packsFocus,
                  inputFormatters: TextLimits.wholeNumber,
                  keyboardType: TextInputType.number,
                  // Enter goes on to this line's cost. It is asked for here:
                  // TextInputAction.next alone left the keyboard nowhere on
                  // Windows.
                  textInputAction: TextInputAction.next,
                  onFieldSubmitted: (_) => _costFocus.requestFocus(),
                  // Without it, Enter would also move or drop the focus.
                  onEditingComplete: () {},
                  decoration: const InputDecoration(
                    labelText: PurchasesStrings.columnPacks,
                    errorMaxLines: 3,
                  ),
                  autovalidateMode: AutovalidateMode.always,
                  validator: (_) => widget.errors.packs,
                  onChanged: widget.onPacksChanged,
                ),
              ),
              SizedBox(
                width: AppSpacing.purchaseCostWidth,
                child: AmountField(
                  controller: _cost,
                  focusNode: _costFocus,
                  label: PurchasesStrings.columnCostPerPack,
                  autovalidateMode: AutovalidateMode.always,
                  validator: (_) =>
                      widget.errors.cost ?? widget.errors.subtotal,
                  onChanged: widget.onCostChanged,
                  onSubmitted: (_) => widget.onCostSubmitted(),
                ),
              ),
              SizedBox(
                width: AppSpacing.compactColumnWidth,
                child: LineFigure(
                  label: PurchasesStrings.columnUnits,
                  value: line.units == null
                      ? null
                      : Money.formatQuantity(line.units!),
                ),
              ),
              SizedBox(
                width: AppSpacing.numericColumnWidth,
                child: LineFigure(
                  label: PurchasesStrings.columnCostPerUnit,
                  value: line.costPerUnit == null
                      ? null
                      : Money.format(line.costPerUnit!),
                ),
              ),
              SizedBox(
                width: AppSpacing.numericColumnWidth,
                child: LineFigure(
                  label: PurchasesStrings.columnSubtotal,
                  value: line.subtotal == null
                      ? null
                      : Money.format(line.subtotal!),
                ),
              ),
              TextButton(
                onPressed: widget.onRemoved,
                child: const Text(PurchasesStrings.removeLine),
              ),
            ],
          ),
          CostPreview(
            costBefore: line.product.averageCost,
            costAfter: widget.costAfter,
            warnings: widget.warnings,
          ),
        ],
      ),
    );
  }
}
