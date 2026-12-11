import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/forms/validated_submit.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/domain/entities/payment_method.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';
import 'package:licoreria_system/features/sales/presentation/forms/sale_labels.dart';
import 'package:licoreria_system/features/sales/presentation/forms/sales_field_validators.dart';
import 'package:licoreria_system/features/sales/presentation/widgets/atoms.dart';
import 'package:licoreria_system/features/sales/presentation/widgets/molecules.dart';

/// Checkout — F1 steps 6 to 8, a dialog over the cart (ADR-0013 rule 4), laid
/// out as the 2026-12-10 redesign's boards D2 to D4.
///
/// Cash is selected on open, with the received field focused: she types what
/// the customer handed over, or presses a round amount, and reads the change
/// on dark. Empty received means the exact amount. F5 to F9 switch method. In
/// mixed the four amounts must add up to the total: until they do, the panel
/// says how much is missing or over and confirming is off. Enter confirms
/// from anywhere, Esc goes back to the cart.
///
/// Returns the payments, which add up to the total (BR-22), and the change to
/// show, which is not stored; `null` if she went back.
Future<({List<SalePayment> payments, int change})?> showCheckoutDialog(
  BuildContext context, {
  required int total,
  required String counts,
}) => showDialog<_Result>(
  context: context,
  builder: (_) => _CheckoutDialog(total: total, counts: counts),
);

typedef _Result = ({List<SalePayment> payments, int change});

enum _Mode {
  cash(SalesStrings.keyF5, SalesStrings.methodCash, LogicalKeyboardKey.f5),
  yape(SalesStrings.keyF6, SalesStrings.methodYape, LogicalKeyboardKey.f6),
  plin(SalesStrings.keyF7, SalesStrings.methodPlin, LogicalKeyboardKey.f7),
  card(SalesStrings.keyF8, SalesStrings.methodCard, LogicalKeyboardKey.f8),
  mixed(SalesStrings.keyF9, SalesStrings.methodMixed, LogicalKeyboardKey.f9);

  const _Mode(this.keyLabel, this.label, this.key);

  final String keyLabel;
  final String label;
  final LogicalKeyboardKey key;
}

/// The field she types into: San Blas, 2 px, whether or not it has the focus.
const OutlineInputBorder _activeBorder = OutlineInputBorder(
  borderRadius: AppSpacing.borderRadiusMd,
  borderSide: BorderSide(
    color: AppColors.focus,
    width: AppSpacing.selectionOutlineWidth,
  ),
);

class _CheckoutDialog extends StatefulWidget {
  const _CheckoutDialog({required this.total, required this.counts});

  final int total;
  final String counts;

  @override
  State<_CheckoutDialog> createState() => _CheckoutDialogState();
}

class _CheckoutDialogState extends State<_CheckoutDialog> {
  final _formKey = GlobalKey<FormState>();
  final _received = TextEditingController();
  final _receivedFocus = FocusNode();
  final _parts = {
    for (final method in PaymentMethod.offered) method: TextEditingController(),
  };
  final _partFocus = {
    for (final method in PaymentMethod.offered) method: FocusNode(),
  };

  /// The dialog itself: where the focus waits when no field is shown, so
  /// Enter and the F keys still reach it.
  final _dialogFocus = FocusNode();
  _Mode _mode = _Mode.cash;

  /// The mixed amount she is on: "Poner lo que falta" fills this one.
  PaymentMethod _current = PaymentMethod.offered.first;

  @override
  void initState() {
    super.initState();
    for (final MapEntry(key: method, value: node) in _partFocus.entries) {
      node.addListener(() {
        if (node.hasFocus && _current != method) {
          setState(() => _current = method);
        }
      });
    }
  }

  @override
  void dispose() {
    _received.dispose();
    _receivedFocus.dispose();
    for (final controller in _parts.values) {
      controller.dispose();
    }
    for (final node in _partFocus.values) {
      node.dispose();
    }
    _dialogFocus.dispose();
    super.dispose();
  }

  void _select(_Mode mode) {
    setState(() => _mode = mode);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      switch (mode) {
        case _Mode.cash:
          _receivedFocus.requestFocus();
        case _Mode.mixed:
          _partFocus[_current]!.requestFocus();
        case _Mode.yape || _Mode.plin || _Mode.card:
          _dialogFocus.requestFocus();
      }
    });
  }

  int get _mixedSum => _parts.values.fold(
    0,
    (sum, controller) => sum + SalesFieldValidators.amountOf(controller.text),
  );

  bool get _canConfirm => _mode != _Mode.mixed || _mixedSum == widget.total;

  void _setReceived(int amount) {
    _received.text = Money.formatForInput(amount);
    _receivedFocus.requestFocus();
    setState(() {});
  }

  void _fillRest() {
    final missing = widget.total - _mixedSum;
    if (missing <= 0) return;
    final controller = _parts[_current]!;
    controller.text = Money.formatForInput(
      SalesFieldValidators.amountOf(controller.text) + missing,
    );
    _partFocus[_current]!.requestFocus();
    setState(() {});
  }

  void _submit() {
    if (!_canConfirm) return;
    if (!_formKey.currentState!.validateAndFocusFirstError()) return;
    final total = widget.total;
    final _Result result;
    switch (_mode) {
      case _Mode.cash:
        final received = _received.text.trim().isEmpty
            ? total
            : SalesFieldValidators.amountOf(_received.text);
        result = (
          payments: [SalePayment(method: PaymentMethod.cash, amount: total)],
          change: received - total,
        );
      case _Mode.yape:
        result = _single(PaymentMethod.yape);
      case _Mode.plin:
        result = _single(PaymentMethod.plin);
      case _Mode.card:
        result = _single(PaymentMethod.card);
      case _Mode.mixed:
        result = (
          payments: [
            for (final MapEntry(key: method, value: controller)
                in _parts.entries)
              if (SalesFieldValidators.amountOf(controller.text) > 0)
                SalePayment(
                  method: method,
                  amount: SalesFieldValidators.amountOf(controller.text),
                ),
          ],
          change: 0,
        );
    }
    Navigator.of(context).pop(result);
  }

  _Result _single(PaymentMethod method) => (
    payments: [SalePayment(method: method, amount: widget.total)],
    change: 0,
  );

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.enter): _submit,
        const SingleActivator(LogicalKeyboardKey.numpadEnter): _submit,
        for (final mode in _Mode.values)
          SingleActivator(mode.key): () => _select(mode),
      },
      child: Focus(
        focusNode: _dialogFocus,
        child: Dialog(
          child: SizedBox(
            width: AppSpacing.checkoutDialogWidth,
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
                    _Header(total: widget.total, counts: widget.counts),
                    Row(
                      spacing: AppSpacing.sm,
                      children: [
                        for (final mode in _Mode.values)
                          Expanded(
                            child: _MethodButton(
                              mode: mode,
                              isSelected: mode == _mode,
                              onPressed: () => _select(mode),
                            ),
                          ),
                      ],
                    ),
                    switch (_mode) {
                      _Mode.cash => _cash(),
                      _Mode.yape || _Mode.plin || _Mode.card => _payWith(),
                      _Mode.mixed => _mixed(),
                    },
                    const Divider(),
                    Row(
                      spacing: AppSpacing.md,
                      children: [
                        Expanded(
                          child: Text(
                            _mode == _Mode.mixed
                                ? SalesStrings.confirmNoteMixed
                                : SalesStrings.confirmNote,
                            style: AppTextStyles.caption,
                          ),
                        ),
                        if (!_canConfirm)
                          Flexible(
                            child: Text(
                              AppStrings.replace(SalesStrings.mustBalance, {
                                'total': Money.format(widget.total),
                              }),
                              style: AppTextStyles.bodySmall,
                              textAlign: TextAlign.end,
                            ),
                          ),
                      ],
                    ),
                    DialogActions(
                      backLabel: SalesStrings.back,
                      confirmLabel: SalesStrings.confirmCheckout,
                      onBack: () => Navigator.of(context).pop(),
                      onConfirm: _canConfirm ? _submit : null,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _cash() {
    final total = widget.total;
    final text = _received.text.trim();
    final received = text.isEmpty ? total : Money.parse(text);
    final difference = received == null ? null : received - total;
    final quick = {for (final step in _roundSteps) (total ~/ step + 1) * step};
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.lg,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: [
              const Text(SalesStrings.received, style: AppTextStyles.label),
              TextFormField(
                controller: _received,
                focusNode: _receivedFocus,
                autofocus: true,
                style: AppTextStyles.statFigure,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: _amountFormatters,
                decoration: InputDecoration(
                  prefixText: '${AppStrings.currencySymbol} ',
                  prefixStyle: AppTextStyles.statFigure,
                  hintText: Money.formatForInput(total),
                  hintStyle: AppTextStyles.statFigure.copyWith(
                    color: AppColors.textMuted,
                  ),
                  enabledBorder: _activeBorder,
                  focusedBorder: _activeBorder,
                ),
                validator: (text) =>
                    SalesFieldValidators.received(text, total: total),
                onChanged: (_) => setState(() {}),
              ),
              Row(
                spacing: AppSpacing.sm,
                children: [
                  Expanded(
                    child: _QuickButton(
                      label: SalesStrings.exact,
                      onPressed: () => _setReceived(total),
                    ),
                  ),
                  for (final amount in quick)
                    Expanded(
                      child: _QuickButton(
                        label: Money.format(amount),
                        onPressed: () => _setReceived(amount),
                      ),
                    ),
                ],
              ),
              const Text(
                SalesStrings.receivedHelp,
                style: AppTextStyles.caption,
              ),
            ],
          ),
        ),
        SizedBox(
          width: AppSpacing.changePanelWidth,
          child: _DarkFigure(
            label: (difference ?? 0) >= 0
                ? SalesStrings.change
                : SalesStrings.missing,
            amount: (difference ?? 0).abs(),
            detail: received == null
                ? null
                : AppStrings.replace(SalesStrings.changeFormula, {
                    'received': Money.format(received),
                    'total': Money.format(total),
                  }),
          ),
        ),
      ],
    );
  }

  Widget _payWith() => Text(
    AppStrings.replace(SalesStrings.payWith, {
      'amount': Money.format(widget.total),
      'method': _mode.label,
    }),
    style: AppTextStyles.cardTitle,
  );

  Widget _mixed() {
    final missing = widget.total - _mixedSum;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.lg,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: [
              for (final (index, method) in PaymentMethod.offered.indexed)
                Row(
                  spacing: AppSpacing.md,
                  children: [
                    SizedBox(
                      width: AppSpacing.labelColumnWidth,
                      child: Text(
                        SaleLabels.method(method),
                        style: AppTextStyles.button.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Expanded(
                      child: TextFormField(
                        controller: _parts[method],
                        focusNode: _partFocus[method],
                        autofocus: index == 0,
                        textAlign: TextAlign.end,
                        style: AppTextStyles.priceLarge,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: _amountFormatters,
                        decoration: InputDecoration(
                          hintText: Money.format(0),
                          hintStyle: AppTextStyles.priceLarge.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                        validator: SalesFieldValidators.part,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ],
                ),
              const KeyHint(
                keys: [SalesStrings.keyTab],
                label: SalesStrings.mixedHelp,
              ),
            ],
          ),
        ),
        SizedBox(
          width: AppSpacing.changePanelWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.md,
            children: [
              _MixedStatus(paid: _mixedSum, total: widget.total),
              ExcludeFocus(
                child: OutlinedButton(
                  onPressed: missing > 0 ? _fillRest : null,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.link,
                    side: const BorderSide(color: AppColors.link),
                    minimumSize: const Size.fromHeight(
                      AppSpacing.xxl + AppSpacing.sm,
                    ),
                    padding: AppSpacing.horizontalPaddingMd,
                  ),
                  child: Text(
                    AppStrings.replace(SalesStrings.fillRest, {
                      'method': SaleLabels.method(_current),
                    }),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// The round amounts offered beside "Exacto": the next S/ 50 and S/ 100.
  static const List<int> _roundSteps = [5000, 10000];

  static final List<TextInputFormatter> _amountFormatters = [
    FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
  ];
}

class _Header extends StatelessWidget {
  const _Header({required this.total, required this.counts});

  final int total;
  final String counts;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                SalesStrings.checkoutTitle,
                style: AppTextStyles.sectionTitle,
              ),
              Text(counts, style: AppTextStyles.bodySmall),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Text(SalesStrings.total, style: AppTextStyles.label),
            Text(Money.format(total), style: AppTextStyles.saleTotal),
          ],
        ),
      ],
    );
  }
}

/// One payment method, with its F key: the selected one is San Blas on a tint,
/// 2 px, never teja (teja is confirming).
class _MethodButton extends StatelessWidget {
  const _MethodButton({
    required this.mode,
    required this.isSelected,
    required this.onPressed,
  });

  final _Mode mode;
  final bool isSelected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ExcludeFocus(
      child: Semantics(
        selected: isSelected,
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(AppSpacing.xxxl),
            padding: AppSpacing.horizontalPaddingSm,
            backgroundColor: isSelected
                ? AppColors.infoSurface
                : AppColors.surface,
            foregroundColor: isSelected
                ? AppColors.info
                : AppColors.textPrimary,
            side: isSelected
                ? const BorderSide(
                    color: AppColors.info,
                    width: AppSpacing.selectionOutlineWidth,
                  )
                : const BorderSide(color: AppColors.borderStrong),
            textStyle: isSelected
                ? AppTextStyles.button.copyWith(fontWeight: FontWeight.w700)
                : AppTextStyles.button,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: AppSpacing.xs,
            children: [
              KeyCap(mode.keyLabel),
              Flexible(
                child: Text(mode.label, overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickButton extends StatelessWidget {
  const _QuickButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ExcludeFocus(
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(AppSpacing.xxl + AppSpacing.sm),
          padding: AppSpacing.horizontalPaddingSm,
          foregroundColor: AppColors.textPrimary,
        ),
        child: Text(label, overflow: TextOverflow.ellipsis),
      ),
    );
  }
}

/// The change, white on dark: the second figure read from across the counter.
class _DarkFigure extends StatelessWidget {
  const _DarkFigure({
    required this.label,
    required this.amount,
    required this.detail,
  });

  final String label;
  final int amount;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final onDark = AppTextStyles.label.copyWith(color: AppColors.textOnDark);
    return Container(
      padding: AppSpacing.paddingLg,
      decoration: const BoxDecoration(
        color: AppColors.n900,
        borderRadius: AppSpacing.borderRadiusLg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.xxs,
        children: [
          Text(label, style: onDark),
          Text(
            Money.format(amount),
            style: AppTextStyles.figureXL.copyWith(color: AppColors.n0),
          ),
          if (detail case final detail?)
            Text(
              detail,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textOnDark,
              ),
            ),
        ],
      ),
    );
  }
}

/// How the mixed amounts stand against the total: missing (warning), over
/// (danger: in mixed there is no change) or complete.
class _MixedStatus extends StatelessWidget {
  const _MixedStatus({required this.paid, required this.total});

  final int paid;
  final int total;

  @override
  Widget build(BuildContext context) {
    final difference = total - paid;
    final values = {'paid': Money.format(paid), 'total': Money.format(total)};
    final (color, surface, title, detail) = switch (difference) {
      > 0 => (
        AppColors.warning,
        AppColors.warningSurface,
        SalesStrings.mixedMissing,
        AppStrings.replace(SalesStrings.mixedProgress, values),
      ),
      < 0 => (
        AppColors.danger,
        AppColors.dangerSurface,
        SalesStrings.mixedOver,
        AppStrings.replace(SalesStrings.mixedOverHelp, values),
      ),
      _ => (
        AppColors.success,
        AppColors.successSurface,
        SalesStrings.mixedComplete,
        AppStrings.replace(SalesStrings.mixedProgress, values),
      ),
    };
    return Container(
      padding: AppSpacing.paddingLg,
      decoration: BoxDecoration(
        color: surface,
        borderRadius: AppSpacing.borderRadiusLg,
        border: Border.all(color: color),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xxs,
        children: [
          Text(title, style: AppTextStyles.label.copyWith(color: color)),
          Text(
            Money.format(difference == 0 ? total : difference.abs()),
            style: AppTextStyles.saleTotal.copyWith(color: color),
          ),
          Text(detail, style: AppTextStyles.bodySmall.copyWith(color: color)),
          if (difference >= 0) ...[
            AppSpacing.verticalXxs,
            ClipRRect(
              borderRadius: AppSpacing.borderRadiusSm,
              child: LinearProgressIndicator(
                value: total == 0 ? 1 : paid / total,
                minHeight: AppSpacing.sm,
                backgroundColor: AppColors.surface,
                color: color,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
