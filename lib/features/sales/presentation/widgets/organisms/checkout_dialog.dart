import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:licoreria_system/core/boleta/boleta.dart';
import 'package:licoreria_system/core/boleta/boleta_book.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/constants/payment_strings.dart';
import 'package:licoreria_system/core/design_system/forms/validated_submit.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/design_system/widgets/boleta_fields.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/core/tab/tab_customer.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';
import 'package:licoreria_system/features/sales/presentation/forms/checkout_amounts.dart';
import 'package:licoreria_system/features/sales/presentation/forms/sales_field_validators.dart';
import 'package:licoreria_system/features/sales/presentation/widgets/atoms.dart';
import 'package:licoreria_system/features/sales/presentation/widgets/molecules.dart';
import 'package:licoreria_system/features/sales/presentation/widgets/organisms/tab_customer_picker.dart';

/// Checkout — F1 steps 6 to 8, a dialog over the cart (ADR-0013 rule 4), laid
/// out as the 2026-12-10 redesign's boards D2 to D4.
///
/// Cash is selected on open, with the received field focused: she types what
/// the customer handed over, or presses a round amount, and reads the change
/// on dark. Empty received means the exact amount. F5 to F9 switch method, and
/// F3 puts it all on a customer's tab. In mixed the amounts must add up to the
/// total: until they do, the panel says how much is missing or over and
/// confirming is off. With an amount that cannot be read the panel shows no
/// figure, and confirming stays on to say so under its field. Enter confirms
/// from anywhere, Esc goes back to the cart.
///
/// Anything on the tab needs a customer from [tabCustomers] (BR-80): until one
/// is picked, confirming is off.
///
/// F4 records the next Boleta of the book with the sale (BR-41): the system
/// fills in its number, and she types one only if the paper differs. When
/// [merchandise] calls for one, a line says so and does not stop her (BR-43,
/// decided 2026-12-11). [boletaBook] is `null` until it has been read: no
/// reminder then, and no number filled in.
///
/// The result is the payments, which add up to the total (BR-22), the change
/// to show, which is not stored, the Boleta, and the customer of the tab part.
///
/// [onSubmit] records it and answers `null`, or why it was refused: the dialog
/// then stays open and says so, with what she typed still there.
Future<void> showCheckoutDialog(
  BuildContext context, {
  required int total,
  required int merchandise,
  required String counts,
  required BoletaBook? boletaBook,
  required List<TabCustomer> tabCustomers,
  required Future<String?> Function(CheckoutResult) onSubmit,
}) => showDialog<void>(
  context: context,
  builder: (_) => _CheckoutDialog(
    total: total,
    merchandise: merchandise,
    counts: counts,
    boletaBook: boletaBook,
    tabCustomers: tabCustomers,
    onSubmit: onSubmit,
  ),
);

typedef CheckoutResult = ({
  List<SalePayment> payments,
  int change,
  Boleta? boleta,
  String? customerId,
});
typedef _Paid = ({List<SalePayment> payments, int change});

enum _Mode {
  cash(SalesStrings.keyF5, PaymentStrings.cash, LogicalKeyboardKey.f5),
  yape(SalesStrings.keyF6, PaymentStrings.yape, LogicalKeyboardKey.f6),
  plin(SalesStrings.keyF7, PaymentStrings.plin, LogicalKeyboardKey.f7),
  card(SalesStrings.keyF8, PaymentStrings.card, LogicalKeyboardKey.f8),
  mixed(SalesStrings.keyF9, SalesStrings.methodMixed, LogicalKeyboardKey.f9),
  tab(SalesStrings.keyF3, PaymentStrings.tab, LogicalKeyboardKey.f3);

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
  const _CheckoutDialog({
    required this.total,
    required this.merchandise,
    required this.counts,
    required this.boletaBook,
    required this.tabCustomers,
    required this.onSubmit,
  });

  final int total;
  final int merchandise;
  final String counts;
  final BoletaBook? boletaBook;
  final List<TabCustomer> tabCustomers;
  final Future<String?> Function(CheckoutResult) onSubmit;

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

  final _boleta = BoletaFieldsController();
  bool _withBoleta = false;

  /// Whose tab it goes on, kept while she switches between methods.
  TabCustomer? _customer;
  final _customerFocus = FocusNode();

  bool _isSubmitting = false;

  /// Why the last attempt was refused.
  String? _refusal;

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
    _customerFocus.dispose();
    _boleta.dispose();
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
        case _Mode.tab when _customer == null && widget.tabCustomers.isNotEmpty:
          _customerFocus.requestFocus();
        case _Mode.yape || _Mode.plin || _Mode.card || _Mode.tab:
          _dialogFocus.requestFocus();
      }
    });
  }

  /// Picked, the keyboard goes to the dialog, where Enter confirms; to pick
  /// another one, back to the search.
  void _setCustomer(TabCustomer? customer) {
    setState(() {
      _refusal = null;
      _customer = customer;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      (customer == null ? _customerFocus : _dialogFocus).requestFocus();
    });
  }

  /// The threshold the total went over, when the Boleta needs the DNI (BR-42).
  int? get _idNumberRequiredOver {
    final book = widget.boletaBook;
    return book != null && book.requiresIdNumber(widget.total)
        ? book.idNumberThreshold
        : null;
  }

  /// F4: takes the next Boleta of the book, or puts it away. The keyboard
  /// stays on the payment unless there is something to type.
  void _toggleBoleta() {
    setState(() {
      _refusal = null;
      _withBoleta = !_withBoleta;
      if (_withBoleta) _boleta.suggest(widget.boletaBook);
    });
    if (!_withBoleta || (!_boleta.isEditing && _idNumberRequiredOver == null)) {
      _select(_mode);
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_boleta.isEditing) {
        _boleta.focusFirst();
      } else {
        _boleta.idNumberFocus.requestFocus();
      }
    });
  }

  /// Each mixed amount as typed, in céntimos; an empty one is zero.
  Map<PaymentMethod, int> get _amounts => {
    for (final MapEntry(key: method, value: controller) in _parts.entries)
      method: SalesFieldValidators.amountOf(controller.text),
  };

  int get _missing =>
      CheckoutAmounts.missing(total: widget.total, parts: _amounts);

  bool get _hasUnreadablePart => _parts.values.any(
    (controller) => SalesFieldValidators.part(controller.text) != null,
  );

  /// What of the sale goes on the tab as it stands.
  int get _onTab => switch (_mode) {
    _Mode.tab => widget.total,
    _Mode.mixed => _amounts[PaymentMethod.tab] ?? 0,
    _Mode.cash || _Mode.yape || _Mode.plin || _Mode.card => 0,
  };

  /// Why confirming is off, or `null` when it is on.
  ///
  /// An amount that cannot be read counts as zero, so the parts may not add
  /// up: confirm stays on for it, to say so under its field (ADR-0039).
  String? get _whyNot {
    if (_mode == _Mode.mixed) {
      if (_hasUnreadablePart) return null;
      if (_missing != 0) {
        return AppStrings.replace(SalesStrings.mustBalance, {
          'total': Money.format(widget.total),
        });
      }
    }
    if (_onTab > 0 && _customer == null) return SalesStrings.tabPickToConfirm;
    return null;
  }

  bool get _canConfirm => _whyNot == null;

  String get _confirmNote {
    final customer = _customer;
    if (_onTab > 0 && customer != null) {
      return AppStrings.replace(SalesStrings.confirmNoteTab, {
        'amount': Money.format(_onTab),
        'name': customer.name,
      });
    }
    return _mode == _Mode.mixed
        ? SalesStrings.confirmNoteMixed
        : SalesStrings.confirmNote;
  }

  void _setReceived(int amount) {
    _received.text = Money.formatForInput(amount);
    _receivedFocus.requestFocus();
    setState(() {});
  }

  void _fillRest() {
    final missing = _missing;
    if (missing <= 0) return;
    final controller = _parts[_current]!;
    controller.text = Money.formatForInput(
      SalesFieldValidators.amountOf(controller.text) + missing,
    );
    _partFocus[_current]!.requestFocus();
    setState(() {});
  }

  Future<void> _submit() async {
    if (_whyNot == SalesStrings.tabPickToConfirm) {
      // All that is missing is whose tab: Enter goes there.
      _customerFocus.requestFocus();
      return;
    }
    if (!_canConfirm || _isSubmitting) return;
    if (!_formKey.currentState!.validateAndFocusFirstError()) return;
    final total = widget.total;
    final _Paid result;
    switch (_mode) {
      case _Mode.cash:
        result = (
          payments: [SalePayment(method: PaymentMethod.cash, amount: total)],
          change: CheckoutAmounts.change(
            total: total,
            received: _received.text.trim().isEmpty
                ? null
                : SalesFieldValidators.amountOf(_received.text),
          ),
        );
      case _Mode.yape:
        result = _single(PaymentMethod.yape);
      case _Mode.plin:
        result = _single(PaymentMethod.plin);
      case _Mode.card:
        result = _single(PaymentMethod.card);
      case _Mode.tab:
        result = _single(PaymentMethod.tab);
      case _Mode.mixed:
        result = (payments: CheckoutAmounts.mixedPayments(_amounts), change: 0);
    }
    setState(() {
      _isSubmitting = true;
      _refusal = null;
    });
    final refusal = await widget.onSubmit((
      payments: result.payments,
      change: result.change,
      boleta: _withBoleta ? _boleta.value : null,
      customerId: _onTab > 0 ? _customer?.id : null,
    ));
    // Already on its way out: closing it again would close the page behind.
    if (!mounted || !ModalRoute.of(context)!.isActive) return;
    if (refusal == null) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _isSubmitting = false;
      _refusal = refusal;
    });
  }

  _Paid _single(PaymentMethod method) => (
    payments: [SalePayment(method: method, amount: widget.total)],
    change: 0,
  );

  @override
  Widget build(BuildContext context) {
    // Leaving while it saves would lose the answer, a refusal included.
    return PopScope(
      canPop: !_isSubmitting,
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.enter): _submit,
          const SingleActivator(LogicalKeyboardKey.numpadEnter): _submit,
          for (final mode in _Mode.values)
            SingleActivator(mode.key): () => _select(mode),
          const SingleActivator(LogicalKeyboardKey.f4): _toggleBoleta,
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
                      ?switch (_mode) {
                        _Mode.cash => _cash(),
                        _Mode.yape || _Mode.plin || _Mode.card => _payWith(),
                        _Mode.mixed => _mixed(),
                        _Mode.tab => null,
                      },
                      if (_onTab > 0)
                        TabCustomerPicker(
                          customers: widget.tabCustomers,
                          selected: _customer,
                          charge: _onTab,
                          focusNode: _customerFocus,
                          onChanged: _setCustomer,
                        ),
                      const Divider(),
                      _boletaSection(),
                      const Divider(),
                      Row(
                        spacing: AppSpacing.md,
                        children: [
                          Expanded(
                            child: Text(
                              _confirmNote,
                              style: AppTextStyles.caption,
                            ),
                          ),
                          if (_whyNot case final reason?)
                            Flexible(
                              child: Text(
                                reason,
                                style: AppTextStyles.bodySmall,
                                textAlign: TextAlign.end,
                              ),
                            ),
                        ],
                      ),
                      if (_refusal case final refusal?)
                        Text(refusal, style: AppTextStyles.error),
                      DialogActions(
                        backLabel: SalesStrings.back,
                        confirmLabel: SalesStrings.confirmCheckout,
                        onBack: () => Navigator.of(context).maybePop(),
                        onConfirm: _canConfirm ? _submit : null,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _boletaSection() {
    final book = widget.boletaBook;
    final isDue =
        !_withBoleta && (book?.callsForBoleta(widget.merchandise) ?? false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        Row(
          spacing: AppSpacing.md,
          children: [
            ExcludeFocus(
              child: Semantics(
                toggled: _withBoleta,
                child: OutlinedButton(
                  onPressed: _toggleBoleta,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: AppSpacing.xs,
                    children: [
                      const KeyCap(SalesStrings.keyF4),
                      Text(
                        _withBoleta
                            ? SalesStrings.boletaRemove
                            : SalesStrings.boletaToggle,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (isDue)
              Expanded(
                child: Text(
                  AppStrings.replace(SalesStrings.boletaDue, {
                    'amount': Money.format(book!.documentThreshold),
                  }),
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.warning,
                  ),
                ),
              ),
          ],
        ),
        if (_withBoleta)
          BoletaFields(
            controller: _boleta,
            idNumberRequiredOver: _idNumberRequiredOver,
          ),
      ],
    );
  }

  Widget _cash() {
    final total = widget.total;
    final text = _received.text.trim();
    final received = text.isEmpty ? total : Money.parse(text);
    final difference = received == null ? null : received - total;
    final quick = CheckoutAmounts.roundAmounts(total);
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
            amount: difference?.abs(),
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
    final missing = _missing;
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
                        PaymentStrings.of(method),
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
              _MixedStatus(
                paid: _hasUnreadablePart ? null : widget.total - missing,
                total: widget.total,
              ),
              ExcludeFocus(
                child: OutlinedButton(
                  // What is missing is not known while an amount cannot be
                  // read, and filling would overwrite what she typed.
                  onPressed: missing > 0 && !_hasUnreadablePart
                      ? _fillRest
                      : null,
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
                      'method': PaymentStrings.of(_current),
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

  /// `null` when what is typed cannot be read.
  final int? amount;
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
          Text(switch (amount) {
            null => SalesStrings.noValue,
            final amount => Money.format(amount),
          }, style: AppTextStyles.figureXL.copyWith(color: AppColors.n0)),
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
/// (danger: in mixed there is no change) or complete. With an amount that
/// cannot be read there is no figure to show.
class _MixedStatus extends StatelessWidget {
  const _MixedStatus({required this.paid, required this.total});

  /// `null` when one of the amounts cannot be read.
  final int? paid;
  final int total;

  @override
  Widget build(BuildContext context) {
    final paid = this.paid;
    final difference = paid == null ? null : total - paid;
    final values = {
      'paid': Money.format(paid ?? 0),
      'total': Money.format(total),
    };
    final (color, surface, title, detail) = switch (difference) {
      null => (
        AppColors.warning,
        AppColors.warningSurface,
        SalesStrings.mixedMissing,
        null,
      ),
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
          Text(switch (difference) {
            null => SalesStrings.noValue,
            0 => Money.format(total),
            _ => Money.format(difference.abs()),
          }, style: AppTextStyles.saleTotal.copyWith(color: color)),
          if (detail != null)
            Text(detail, style: AppTextStyles.bodySmall.copyWith(color: color)),
          if (paid != null && paid <= total) ...[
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
