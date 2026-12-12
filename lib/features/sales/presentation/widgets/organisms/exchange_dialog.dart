import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/forms/text_limits.dart';
import 'package:licoreria_system/core/design_system/forms/validated_submit.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/design_system/widgets/dialog_shortcuts.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart_line.dart';
import 'package:licoreria_system/features/sales/domain/entities/packaging_deposit.dart';
import 'package:licoreria_system/features/sales/presentation/forms/sales_field_validators.dart';
import 'package:licoreria_system/features/sales/presentation/widgets/atoms.dart';
import 'package:licoreria_system/features/sales/presentation/widgets/molecules.dart';

/// F4: how many empties the customer handed over for the selected line, per
/// returnable type — F3, BR-33 — laid out as the 2026-12-10 redesign's board
/// D1. What is not handed over is charged as a deposit, and the pips under
/// each count show it as she types. Returns the counts by returnable product
/// id, or `null`.
///
/// ↑ and ↓ move between returnables; "Trae todos" is the full exchange (F3a)
/// in one press.
Future<Map<String, int>?> showExchangeDialog(
  BuildContext context, {
  required CartLine line,
}) => showDialog<Map<String, int>>(
  context: context,
  builder: (_) => _ExchangeDialog(line: line),
);

class _ExchangeDialog extends StatefulWidget {
  const _ExchangeDialog({required this.line});

  final CartLine line;

  @override
  State<_ExchangeDialog> createState() => _ExchangeDialogState();
}

class _ExchangeDialogState extends State<_ExchangeDialog> {
  final _formKey = GlobalKey<FormState>();
  late final List<PackagingDeposit> _deposits = widget.line.packaging.deposits;
  late final Map<String, TextEditingController> _counts = {
    for (final deposit in _deposits)
      deposit.returnableProductId: TextEditingController(
        text: '${widget.line.exchangedFor(deposit.returnableProductId)}',
      ),
  };
  late final List<FocusNode> _focus = [for (final _ in _deposits) FocusNode()];

  @override
  void initState() {
    super.initState();
    // Focusing a count selects it, so the number she types replaces it.
    for (final (index, node) in _focus.indexed) {
      node.addListener(() {
        if (!node.hasFocus) return;
        final controller = _counts[_deposits[index].returnableProductId]!;
        controller.selection = TextSelection(
          baseOffset: 0,
          extentOffset: controller.text.length,
        );
      });
    }
  }

  @override
  void dispose() {
    for (final controller in _counts.values) {
      controller.dispose();
    }
    for (final node in _focus) {
      node.dispose();
    }
    super.dispose();
  }

  int _carried(PackagingDeposit deposit) =>
      widget.line.carriedFor(deposit.returnableProductId);

  /// What the field holds, between none and all of what the line carries.
  int _brought(PackagingDeposit deposit) {
    final value = int.tryParse(_counts[deposit.returnableProductId]!.text) ?? 0;
    return value.clamp(0, _carried(deposit));
  }

  void _set(PackagingDeposit deposit, int value) {
    _counts[deposit.returnableProductId]!.text =
        '${value.clamp(0, _carried(deposit))}';
    setState(() {});
  }

  void _setAll({required bool brought}) {
    for (final deposit in _deposits) {
      _counts[deposit.returnableProductId]!.text = brought
          ? '${_carried(deposit)}'
          : '0';
    }
    setState(() {});
  }

  void _move(int step) {
    final current = _focus.indexWhere((node) => node.hasFocus);
    final next = (current < 0 ? 0 : current + step).clamp(0, _focus.length - 1);
    _focus[next].requestFocus();
  }

  void _submit() {
    if (!_formKey.currentState!.validateAndFocusFirstError()) return;
    Navigator.of(context).pop({
      for (final MapEntry(key: id, value: controller) in _counts.entries)
        id: int.parse(controller.text.trim()),
    });
  }

  @override
  Widget build(BuildContext context) {
    final line = widget.line;
    return DialogShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.enter): _submit,
        const SingleActivator(LogicalKeyboardKey.numpadEnter): _submit,
        const SingleActivator(LogicalKeyboardKey.arrowUp): () => _move(-1),
        const SingleActivator(LogicalKeyboardKey.arrowDown): () => _move(1),
      },
      child: Dialog(
        child: SizedBox(
          width: AppSpacing.exchangeDialogWidth,
          child: SingleChildScrollView(
            padding: AppSpacing.paddingXl,
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteractionIfError,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.lg,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        SalesStrings.exchangeTitle,
                        style: AppTextStyles.sectionTitle,
                      ),
                      Text(
                        AppStrings.replace(SalesStrings.exchangeSubtitle, {
                          'product': line.packaging.productName,
                          'packaging': line.packaging.packagingName,
                          'quantity': '${line.quantity}',
                        }),
                        style: AppTextStyles.bodySecondary,
                      ),
                    ],
                  ),
                  for (final (index, deposit) in _deposits.indexed)
                    _ReturnableCard(
                      deposit: deposit,
                      controller: _counts[deposit.returnableProductId]!,
                      focusNode: _focus[index],
                      autofocus: index == 0,
                      carried: _carried(deposit),
                      brought: _brought(deposit),
                      onChanged: (value) => _set(deposit, value),
                      onTyped: () => setState(() {}),
                    ),
                  const _Legend(),
                  Row(
                    spacing: AppSpacing.sm,
                    children: [
                      _SecondaryButton(
                        label: SalesStrings.exchangeAll,
                        onPressed: () => _setAll(brought: true),
                      ),
                      _SecondaryButton(
                        label: SalesStrings.exchangeNone,
                        onPressed: () => _setAll(brought: false),
                      ),
                    ],
                  ),
                  DialogActions(
                    backLabel: SalesStrings.cancel,
                    confirmLabel: SalesStrings.accept,
                    onBack: () => Navigator.of(context).pop(),
                    onConfirm: _submit,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One returnable type: its stepper, and the pips with what is charged.
class _ReturnableCard extends StatelessWidget {
  const _ReturnableCard({
    required this.deposit,
    required this.controller,
    required this.focusNode,
    required this.autofocus,
    required this.carried,
    required this.brought,
    required this.onChanged,
    required this.onTyped,
  });

  final PackagingDeposit deposit;
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool autofocus;
  final int carried;
  final int brought;
  final ValueChanged<int> onChanged;
  final VoidCallback onTyped;

  @override
  Widget build(BuildContext context) {
    final charged = carried - brought;
    final green = AppTextStyles.bodyStrong.copyWith(
      color: AppColors.returnable,
    );
    return Container(
      padding: AppSpacing.paddingLg,
      decoration: BoxDecoration(
        borderRadius: AppSpacing.borderRadiusMd,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          Row(
            spacing: AppSpacing.sm,
            children: [
              Expanded(
                child: Text(
                  deposit.returnableName,
                  style: AppTextStyles.cardTitle.copyWith(
                    color: AppColors.returnable,
                  ),
                ),
              ),
              _StepButton(
                icon: Icons.remove,
                tooltip: SalesStrings.decrease,
                onPressed: brought > 0 ? () => onChanged(brought - 1) : null,
              ),
              SizedBox(
                width: AppSpacing.stepperFieldWidth,
                child: TextFormField(
                  controller: controller,
                  focusNode: focusNode,
                  autofocus: autofocus,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.statFigure,
                  inputFormatters: TextLimits.wholeNumber,
                  validator: (text) =>
                      SalesFieldValidators.exchanged(text, carried: carried),
                  onChanged: (_) => onTyped(),
                ),
              ),
              _StepButton(
                icon: Icons.add,
                tooltip: SalesStrings.increase,
                onPressed: brought < carried
                    ? () => onChanged(brought + 1)
                    : null,
              ),
              SizedBox(
                width: AppSpacing.xxxl + AppSpacing.lg,
                child: Text(
                  AppStrings.replace(SalesStrings.ofCarried, {
                    'carried': '$carried',
                  }),
                  style: AppTextStyles.input.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: const BoxDecoration(
              color: AppColors.returnableSurface,
              borderRadius: AppSpacing.borderRadiusMd,
            ),
            child: Row(
              spacing: AppSpacing.md,
              children: [
                Expanded(
                  child: ReturnablePips(brought: brought, charged: charged),
                ),
                Flexible(
                  child: Text(
                    switch (charged) {
                      0 => SalesStrings.returnsAllNoDeposit,
                      1 => AppStrings.replace(SalesStrings.chargedDepositsOne, {
                        'amount': Money.format(deposit.deposit),
                      }),
                      _ => AppStrings.replace(SalesStrings.chargedDeposits, {
                        'count': '$charged',
                        'amount': Money.format(charged * deposit.deposit),
                      }),
                    },
                    style: charged == 0 ? green : AppTextStyles.bodyStrong,
                    textAlign: TextAlign.end,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return ExcludeFocus(
      child: SizedBox.square(
        dimension: AppSpacing.xxxl,
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.zero,
            foregroundColor: AppColors.textPrimary,
          ),
          child: Icon(icon, semanticLabel: tooltip),
        ),
      ),
    );
  }
}

class _SecondaryButton extends StatelessWidget {
  const _SecondaryButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ExcludeFocus(
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, AppSpacing.xxl + AppSpacing.sm),
          padding: AppSpacing.horizontalPaddingLg,
          foregroundColor: AppColors.textPrimary,
        ),
        child: Text(label),
      ),
    );
  }
}

/// What a pip and a ring mean, and the keys.
class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    return const Row(
      spacing: AppSpacing.md,
      children: [
        ReturnablePip(filled: true),
        Text(SalesStrings.legendBrings, style: AppTextStyles.caption),
        ReturnablePip(filled: false),
        Text(SalesStrings.legendCharged, style: AppTextStyles.caption),
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: KeyHint(
              keys: [SalesStrings.keyUp, SalesStrings.keyDown],
              label: SalesStrings.legendKeys,
            ),
          ),
        ),
      ],
    );
  }
}
