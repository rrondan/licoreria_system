import 'dart:ui' show AppExitResponse;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:licoreria_system/core/cash/selling_status.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/widgets/question_dialog.dart';
import 'package:licoreria_system/core/di/injection.dart';
import 'package:licoreria_system/core/navigation/app_shell.dart';
import 'package:licoreria_system/core/navigation/is_covered.dart';
import 'package:licoreria_system/core/navigation/leave_questions.dart';
import 'package:licoreria_system/core/utils/day_label.dart';
import 'package:licoreria_system/core/utils/submission.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/presentation/bloc/sale_bloc.dart';
import 'package:licoreria_system/features/sales/presentation/forms/license_labels.dart';
import 'package:licoreria_system/features/sales/presentation/forms/sale_labels.dart';
import 'package:licoreria_system/features/sales/presentation/forms/sale_query.dart';
import 'package:licoreria_system/features/sales/presentation/forms/scan_detector.dart';
import 'package:licoreria_system/features/sales/presentation/widgets/widgets.dart';

/// "Venta" — F1 to F3, operable by keyboard alone (roadmap, Phase 2), laid out
/// as the 2026-12-10 redesign (the design canvas's "Propuesta" page).
///
/// One field keeps the focus for the whole sale: the scanner types into it,
/// and so does she. Everything else is a key — see [SalePageBody] — and the
/// buttons are there for the mouse.
class SalePage extends StatelessWidget {
  const SalePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<SaleBloc>()..add(const SaleEvent.started()),
      child: const SalePageBody(),
    );
  }
}

/// The screen without its `BlocProvider`, for widget tests.
///
/// Keys, with the focus in the field:
/// - **Enter** adds the code or the highlighted name result; with the field
///   empty, it opens checkout. **F12** opens checkout too (F1 step 6).
/// - **↑ ↓** move through the name results, or through the cart when there
///   are none.
/// - With the field empty: **+** and **−** change the selected line's
///   quantity, **Supr** removes it, **Esc** deselects it. **Esc** with text
///   clears the field.
/// - **F2** chilled, **F3** quantity, **F4** empties — on the selected line.
/// - **F1** shows every key.
///
/// A code that matches nothing (BR-93) stays in the field, selected, with a
/// notice under it: Enter again, or "Darlo de alta", opens quick add; the next
/// scan replaces it.
@visibleForTesting
class SalePageBody extends StatefulWidget {
  const SalePageBody({super.key});

  @override
  State<SalePageBody> createState() => _SalePageBodyState();
}

class _SalePageBodyState extends State<SalePageBody> with AsksBeforeLeaving {
  final _controller = TextEditingController();
  late final _fieldFocus = FocusNode(onKeyEvent: _onFieldKey);
  final _detector = ScanDetector();
  late final AppLifecycleListener _exit;
  bool _isAsking = false;

  /// True while a dialog or quick add is open, so a second key press does
  /// not open another on top.
  bool _busy = false;

  /// Whether the Venta tab is the one shown: the shell keeps the others built,
  /// with their tickers off.
  bool _isShown = true;

  @override
  void initState() {
    super.initState();
    _exit = AppLifecycleListener(onExitRequested: _onExitRequested);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final wasShown = _isShown;
    _isShown = TickerMode.valuesOf(context).enabled;
    if (!_isShown || wasShown) return;
    // Back from another tab: a scan must land in the field, with no click.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _isShown && !_busy) _fieldFocus.requestFocus();
    });
  }

  SaleBloc get _bloc => context.read<SaleBloc>();

  Future<AppExitResponse> _onExitRequested() async =>
      await mayLeave() ? AppExitResponse.exit : AppExitResponse.cancel;

  /// BR-111: "Cambiar usuario" and closing the program lose the cart, so they
  /// ask when there is one. Other tabs, and the screens over this one, keep it.
  /// A sale being recorded stays until it answers. A second request while it
  /// asks leaves the question as it is.
  @override
  Future<bool> mayLeave() async {
    if (_isAsking) return false;
    final ready = _ready;
    if (ready == null) return true;
    if (ready.isSaving) return false;
    final lines = ready.cart.lines.length;
    if (lines == 0) return true;
    _isAsking = true;
    final confirmed = await showQuestionDialog(
      context,
      question: lines == 1
          ? SalesStrings.discardQuestionOne
          : AppStrings.replace(SalesStrings.discardQuestion, {'n': '$lines'}),
      back: SalesStrings.discardBack,
      confirm: SalesStrings.discardConfirm,
    );
    _isAsking = false;
    return confirmed;
  }

  SaleReady? get _ready => switch (_bloc.state) {
    final SaleReady ready => ready,
    _ => null,
  };

  @override
  void dispose() {
    _exit.dispose();
    _controller.dispose();
    _fieldFocus.dispose();
    super.dispose();
  }

  void _onChanged(String text) {
    _detector.textChanged(text);
    _bloc.add(SaleEvent.queryChanged(text));
  }

  void _onSubmitted(String text) {
    final ready = _ready;
    if (ready == null) return;
    if (text.trim().isEmpty) {
      _openCheckout();
      return;
    }
    final (:quantity, :term) = _detector.read(text);
    // A quantity typed but not valid is refused, and the text stays so she
    // can correct it (PR #10 review, B2).
    if (quantity == null) {
      _bloc.add(const SaleEvent.typedQuantityRefused());
      return;
    }
    if (SaleQuery.isBarcode(term)) {
      _bloc.add(SaleEvent.barcodeEntered(barcode: term, quantity: quantity));
    } else {
      final results = ready.results;
      // Nothing found: the text stays, so she can correct it.
      if (results.isEmpty) return;
      _bloc.add(
        SaleEvent.packagingPicked(
          packagingId: results[ready.highlightedResult].packagingId,
          quantity: quantity,
        ),
      );
    }
    _clearField();
  }

  void _clearField() {
    _controller.clear();
    _detector.reset();
  }

  /// BR-93: the code that matched nothing goes back into the field, selected,
  /// so Enter offers quick add and the next scan replaces it.
  void _restoreUnknown(String barcode, int quantity) {
    final text = quantity > 1 ? '$quantity*$barcode' : barcode;
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection(baseOffset: 0, extentOffset: text.length),
    );
    _detector
      ..reset()
      ..textChanged(text);
  }

  KeyEventResult _onFieldKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final ready = _ready;
    if (ready == null) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final isEmpty = _controller.text.isEmpty;
    final selected = ready.selectedLine;

    if (key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.arrowUp) {
      final delta = key == LogicalKeyboardKey.arrowDown ? 1 : -1;
      if (ready.results.isNotEmpty) {
        _bloc.add(SaleEvent.resultHighlightMoved(delta));
        return KeyEventResult.handled;
      }
      if (isEmpty) {
        _bloc.add(SaleEvent.lineSelectionMoved(delta));
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    if (key == LogicalKeyboardKey.escape) {
      if (!isEmpty) {
        _clearField();
        _bloc.add(const SaleEvent.queryChanged(''));
      } else {
        _bloc.add(const SaleEvent.lineSelected(null));
      }
      return KeyEventResult.handled;
    }
    if (!isEmpty || selected == null) return KeyEventResult.ignored;

    final quantity = ready.cart.lines[selected].quantity;
    if (event.character == '+' || key == LogicalKeyboardKey.numpadAdd) {
      _bloc.add(
        SaleEvent.lineQuantityChanged(index: selected, quantity: quantity + 1),
      );
      return KeyEventResult.handled;
    }
    if (event.character == '-' || key == LogicalKeyboardKey.numpadSubtract) {
      _bloc.add(
        SaleEvent.lineQuantityChanged(index: selected, quantity: quantity - 1),
      );
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.delete) {
      _bloc.add(SaleEvent.lineRemoved(selected));
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  /// Runs [action], and then the field takes the focus back. Not under a
  /// question opened meanwhile, as closing the program asks (D38.1): a scan
  /// would go into the cart, and F1 open the help over the question. Closing
  /// the question gives the field its focus back.
  Future<void> _whileBusy(Future<void> Function() action) async {
    if (_busy) return;
    _busy = true;
    try {
      await action();
    } finally {
      _busy = false;
      if (mounted && !isCovered(context)) _fieldFocus.requestFocus();
    }
  }

  Future<void> _openCheckout() => _whileBusy(() async {
    final ready = _ready;
    if (ready == null || !ready.canCheckout) return;
    await showCheckoutDialog(
      context,
      total: ready.cart.total,
      merchandise: ready.cart.merchandiseTotal,
      counts: SaleLabels.counts(ready.cart),
      boletaBook: ready.boletaBook,
      tabCustomers: ready.tabCustomers,
      onSubmit: _record,
    );
  });

  /// Records the sale and answers why it was refused, or `null`. The dialog
  /// says it, so it leaves the screen behind.
  Future<String?> _record(CheckoutResult result) async {
    final bloc = _bloc;
    final settled = bloc.stream.settled(
      (state) => state is SaleReady && state.isSaving,
      orElse: () => bloc.state,
    );
    bloc.add(
      SaleEvent.checkoutConfirmed(
        payments: result.payments,
        change: result.change,
        boleta: result.boleta,
        customerId: result.customerId,
      ),
    );
    final state = await settled;
    if (state == null) return AppStrings.notAnswered;
    final refusal = state is SaleReady ? state.errorMessage : null;
    if (refusal != null) bloc.add(const SaleEvent.messageDismissed());
    return refusal;
  }

  Future<void> _openHelp() => _whileBusy(() => showKeyboardHelpDialog(context));

  void _toggleChilled([int? index]) {
    final selected = index ?? _ready?.selectedLine;
    if (selected != null) _bloc.add(SaleEvent.lineChilledToggled(selected));
  }

  Future<void> _openQuantity([int? index]) => _whileBusy(() async {
    final ready = _ready;
    final selected = index ?? ready?.selectedLine;
    if (ready == null || selected == null) return;
    final quantity = await showQuantityDialog(
      context,
      current: ready.cart.lines[selected].quantity,
    );
    if (quantity == null || !mounted) return;
    _bloc.add(
      SaleEvent.lineQuantityChanged(index: selected, quantity: quantity),
    );
  });

  Future<void> _openExchange([int? index]) => _whileBusy(() async {
    final ready = _ready;
    final selected = index ?? ready?.selectedLine;
    if (ready == null || selected == null) return;
    final line = ready.cart.lines[selected];
    if (!line.packaging.carriesReturnables) return;
    final exchanged = await showExchangeDialog(context, line: line);
    if (exchanged == null || !mounted) return;
    _bloc.add(
      SaleEvent.lineExchangeChanged(index: selected, exchanged: exchanged),
    );
  });

  /// BR-93: quick add opens with the code filled in; on save the product
  /// comes into the cart (F1, unknown product).
  Future<void> _openQuickAdd(String barcode, int quantity) =>
      _whileBusy(() async {
        _clearField();
        final saved = await context.push<bool>(
          Uri(
            path: '/sale/new-product',
            queryParameters: {'barcode': barcode},
          ).toString(),
        );
        if (!mounted) return;
        _bloc.add(
          SaleEvent.quickAddReturned(
            barcode: barcode,
            quantity: quantity,
            saved: saved ?? false,
          ),
        );
      });

  /// "Ver licencia" (BR-128). It opens in Catálogo, so it asks what that tab
  /// would drop, as the user menu does; this one keeps its cart.
  Future<void> _openLicense() async {
    final questions = context
        .getInheritedWidgetOfExactType<LeaveQuestionsScope>()
        ?.questions;
    final may = await questions?.mayReplace(AppShell.catalogTab) ?? true;
    if (may && mounted) context.go('/license');
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.f1): _openHelp,
        const SingleActivator(LogicalKeyboardKey.f12): _openCheckout,
        const SingleActivator(LogicalKeyboardKey.f2): _toggleChilled,
        const SingleActivator(LogicalKeyboardKey.f3): _openQuantity,
        const SingleActivator(LogicalKeyboardKey.f4): _openExchange,
      },
      // No bar of its own: the shell's dark bar names the tab (ADR-0013).
      child: Scaffold(
        body: MultiBlocListener(
          listeners: [
            BlocListener<SaleBloc, SaleState>(
              listenWhen: (previous, current) =>
                  current is SaleReady &&
                  current.quickAddBarcode != null &&
                  (previous is! SaleReady ||
                      previous.quickAddToken != current.quickAddToken),
              listener: (context, state) {
                final ready = state as SaleReady;
                _openQuickAdd(ready.quickAddBarcode!, ready.quickAddQuantity);
              },
            ),
            BlocListener<SaleBloc, SaleState>(
              listenWhen: (previous, current) =>
                  current is SaleReady &&
                  current.unknownBarcode != null &&
                  (previous is! SaleReady ||
                      previous.unknownBarcode != current.unknownBarcode),
              listener: (context, state) {
                final ready = state as SaleReady;
                _restoreUnknown(ready.unknownBarcode!, ready.unknownQuantity);
              },
            ),
          ],
          child: BlocBuilder<SaleBloc, SaleState>(
            builder: (context, state) => switch (state) {
              SaleLoading() => const Center(child: CircularProgressIndicator()),
              SaleFailed(:final message) => Center(child: Text(message)),
              final SaleReady ready => _body(ready),
            },
          ),
        ),
      ),
    );
  }

  Widget _body(SaleReady state) {
    final showResults = SaleQuery.nameTerm(state.query) != null;
    return Padding(
      padding: AppSpacing.pagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          ..._banners(state),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.lg,
              children: [
                Expanded(child: _left(state, showResults: showResults)),
                SizedBox(
                  width: AppSpacing.saleSummaryWidth,
                  child: SaleSummary(
                    state: state,
                    onCheckoutRequested: _openCheckout,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// The field, its keys or notice, and the cart; name results float over
  /// the cart, just under the field, so it does not jump as she types.
  Widget _left(SaleReady state, {required bool showResults}) {
    return Stack(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            SaleSearchField(
              controller: _controller,
              focusNode: _fieldFocus,
              quantity: SaleQuery.explicitQuantity(state.query),
              onChanged: _onChanged,
              onSubmitted: _onSubmitted,
            ),
            if (state.unknownBarcode case final barcode?)
              SaleBanner(
                lead: AppStrings.replace(SalesStrings.unknownCodeLead, {
                  'barcode': barcode,
                }),
                rest: SalesStrings.unknownCodeRest,
                actionLabel: SalesStrings.createProduct,
                actionKey: SalesStrings.keyEnter,
                onAction: () => _bloc.add(const SaleEvent.quickAddRequested()),
                isError: true,
                compact: true,
              )
            else
              SearchHints(isSearching: showResults && state.results.isNotEmpty),
            Expanded(
              child: CartTable(
                state: state,
                onSelected: (index) => _bloc.add(SaleEvent.lineSelected(index)),
                onQuantityChanged: (index, quantity) => _bloc.add(
                  SaleEvent.lineQuantityChanged(
                    index: index,
                    quantity: quantity,
                  ),
                ),
                onQuantityRequested: _openQuantity,
                onChilledToggled: _toggleChilled,
                onExchangeRequested: _openExchange,
                onRemoved: (index) => _bloc.add(SaleEvent.lineRemoved(index)),
              ),
            ),
          ],
        ),
        if (showResults)
          Positioned(
            top: AppSpacing.formRowHeight + AppSpacing.xxs,
            left: 0,
            right: 0,
            bottom: 0,
            child: Align(
              alignment: Alignment.topCenter,
              child: SearchResults(
                query: SaleQuery.nameTerm(state.query) ?? state.query,
                results: state.results,
                highlighted: state.highlightedResult,
                quantity: SaleQuery.explicitQuantity(state.query) ?? 1,
                onPicked: (packaging) {
                  final (:quantity, term: _) = _detector.read(_controller.text);
                  if (quantity == null) {
                    _bloc.add(const SaleEvent.typedQuantityRefused());
                    return;
                  }
                  _bloc.add(
                    SaleEvent.packagingPicked(
                      packagingId: packaging.packagingId,
                      quantity: quantity,
                    ),
                  );
                  _clearField();
                  _fieldFocus.requestFocus();
                },
              ),
            ),
          ),
      ],
    );
  }

  List<Widget> _banners(SaleReady state) => [
    if (state.license case final license?)
      if (LicenseLabels.notice(license) case final notice?)
        SaleBanner(
          lead: notice.lead,
          rest: notice.rest,
          actionLabel: SalesStrings.seeLicense,
          onAction: _openLicense,
          isError: !license.sells,
        ),
    ...switch (state.sellingStatus) {
      SellingNoOpenSession() => [
        _cashBanner(
          lead: SalesStrings.noOpenSessionLead,
          rest: SalesStrings.noOpenSessionRest,
          isError: false,
        ),
      ],
      SellingEarlierDaySession(:final businessDay) => [
        _cashBanner(
          lead: AppStrings.endSentence(
            AppStrings.replace(SalesStrings.earlierDayLead, {
              'day': DayLabel.long(businessDay),
            }),
          ),
          rest: SalesStrings.earlierDayRest,
          isError: true,
        ),
      ],
      SellingOpen() || null => const <Widget>[],
    },
    if (state.errorMessage case final message?)
      SaleBanner(
        lead: message,
        rest: '',
        actionLabel: SalesStrings.dismiss,
        onAction: () => _bloc.add(const SaleEvent.messageDismissed()),
        isError: true,
      ),
  ];

  Widget _cashBanner({
    required String lead,
    required String rest,
    required bool isError,
  }) => SaleBanner(
    lead: lead,
    rest: rest,
    actionLabel: SalesStrings.goToCash,
    // The Caja tab: this one keeps its cart while she is there (ADR-0013).
    onAction: () => context.go('/cash'),
    isError: isError,
  );
}
