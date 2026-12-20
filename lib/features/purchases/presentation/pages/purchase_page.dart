import 'dart:ui' show AppExitResponse;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/forms/text_limits.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/di/injection.dart';
import 'package:licoreria_system/core/navigation/leave_questions.dart';
import 'package:licoreria_system/core/utils/search_query.dart';
import 'package:licoreria_system/core/utils/submission.dart';
import 'package:licoreria_system/features/purchases/constants/purchases_strings.dart';
import 'package:licoreria_system/features/purchases/presentation/bloc/purchase_bloc.dart';
import 'package:licoreria_system/features/purchases/presentation/widgets/widgets.dart';

/// "Compras" — F5: the merchandise that arrived, by pack, and what it does to
/// each product's cost.
///
/// The bloc is the page's own, created here: "Cambiar usuario" leaves the
/// shell, and the purchase being written goes with it, once she says so
/// (BR-115). Leaving for
/// another tab keeps it, since the shell keeps the tab built.
class PurchasePage extends StatelessWidget {
  const PurchasePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<PurchaseBloc>()..add(const PurchaseEvent.started()),
      child: const PurchasePageBody(),
    );
  }
}

/// The screen without its `BlocProvider`, for widget tests.
@visibleForTesting
class PurchasePageBody extends StatelessWidget {
  const PurchasePageBody({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<PurchaseBloc>();
    return Scaffold(
      // No bar of its own: the shell's dark bar names the tab (ADR-0013).
      body: BlocBuilder<PurchaseBloc, PurchaseState>(
        builder: (context, state) => switch (state) {
          PurchaseLoading() => const Center(child: CircularProgressIndicator()),
          PurchaseFailed(:final message) => Center(
            child: Text(message, style: AppTextStyles.error),
          ),
          PurchaseAuthorizing(
            :final administratorName,
            :final pin,
            :final checking,
            :final errorMessage,
          ) =>
            AuthorizationPanel(
              administratorName: administratorName,
              pin: pin,
              checking: checking,
              errorMessage: errorMessage,
              onPinChanged: (pin) => bloc.add(PurchaseEvent.pinChanged(pin)),
              onAuthorize: () =>
                  bloc.add(const PurchaseEvent.authorizationRequested()),
            ),
          final PurchaseWriting writing => _Writing(state: writing),
          PurchaseRecorded(:final purchase) => PurchaseSummary(
            purchase: purchase,
            onNewPurchase: () =>
                bloc.add(const PurchaseEvent.newPurchaseStarted()),
          ),
        },
      ),
    );
  }
}

/// The purchase being written: the document, the search field, the lines
/// and the total.
///
/// Keys, with the focus in the search field: **Enter** adds the code, or the
/// highlighted name result; **↑ ↓** move through the results; **Esc** clears
/// the field.
class _Writing extends StatefulWidget {
  const _Writing({required this.state});

  final PurchaseWriting state;

  @override
  State<_Writing> createState() => _WritingState();
}

class _WritingState extends State<_Writing> with AsksBeforeLeaving {
  late final _search = TextEditingController(text: widget.state.query);
  late final _searchFocus = FocusNode(onKeyEvent: _onSearchKey);
  late final AppLifecycleListener _exit;
  bool _isAsking = false;

  PurchaseBloc get _bloc => context.read<PurchaseBloc>();

  /// A name or a code: room for both, never a counter (BR-119's limits are
  /// for what is stored, and this is not).
  static const int _searchLength = TextLimits.name + TextLimits.barcode;

  @override
  void initState() {
    super.initState();
    _exit = AppLifecycleListener(onExitRequested: _onExitRequested);
  }

  @override
  void didUpdateWidget(_Writing oldWidget) {
    super.didUpdateWidget(oldWidget);
    final query = widget.state.query;
    if (query.isEmpty && _search.text.isNotEmpty) {
      // A line added empties the field for the next scan; the focus goes to
      // the line.
      _search.clear();
    } else if (widget.state.message != null &&
        widget.state.message != oldWidget.state.message &&
        query.isNotEmpty) {
      // A code that added nothing stays, selected: the next scan replaces
      // it.
      _search.selection = TextSelection(
        baseOffset: 0,
        extentOffset: query.length,
      );
    }
  }

  @override
  void dispose() {
    _exit.dispose();
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  KeyEventResult _onSearchKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.arrowUp) {
      if (widget.state.results.isEmpty) return KeyEventResult.ignored;
      _bloc.add(
        PurchaseEvent.resultHighlightMoved(
          key == LogicalKeyboardKey.arrowDown ? 1 : -1,
        ),
      );
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape && _search.text.isNotEmpty) {
      _search.clear();
      _bloc.add(const PurchaseEvent.queryChanged(''));
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Future<void> _discard() async {
    if (!await mayLeave()) return;
    if (mounted) _bloc.add(const PurchaseEvent.discarded());
  }

  Future<AppExitResponse> _onExitRequested() async =>
      await mayLeave() ? AppExitResponse.exit : AppExitResponse.cancel;

  /// Whether the purchase may be lost: asks when it has a line. Closing the
  /// program and "Cambiar usuario" lose it, as discarding it does, so they ask
  /// the same (BR-115). Also from another tab: the shell keeps this one built.
  /// A second request while it asks leaves the question as it is.
  ///
  /// While it records there is nothing to ask: everything stays for the moment
  /// it takes, and then shows the summary or why it was refused.
  @override
  Future<bool> mayLeave() async {
    if (_isAsking || widget.state.recording) return false;
    final lines = widget.state.lines.length;
    if (lines == 0) return true;
    _isAsking = true;
    final confirmed = await showDiscardDialog(context, lineCount: lines);
    _isAsking = false;
    return confirmed;
  }

  /// BR-127: the bloc saves it and chooses it; the dialog stays open with a
  /// refusal until it is saved.
  Future<void> _newSupplier() async {
    final name = await showSupplierDialog(context, onSubmit: _sendSupplier);
    if (name == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppStrings.replace(PurchasesStrings.supplierSaved, {'name': name}),
        ),
      ),
    );
  }

  Future<String?> _sendSupplier(SupplierInput input) async {
    final bloc = _bloc;
    final settled = bloc.stream.settled(
      (state) => state is PurchaseWriting && state.savingSupplier,
      orElse: () => bloc.state,
    );
    bloc.add(
      PurchaseEvent.supplierSubmitted(
        name: input.name,
        ruc: input.ruc,
        phone: input.phone,
        notes: input.notes,
      ),
    );
    final state = await settled;
    if (state == null) return AppStrings.notAnswered;
    return state is PurchaseWriting ? state.supplierError : null;
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final showResults = SearchQuery.nameTerm(state.query) != null;
    return Padding(
      padding: AppSpacing.pagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            spacing: AppSpacing.md,
            children: [
              const Text(
                PurchasesStrings.title,
                style: AppTextStyles.pageTitle,
              ),
              if (state.authorization case final authorization?)
                Text(
                  AppStrings.replace(PurchasesStrings.authorizedBy, {
                    'name': authorization.administratorName,
                  }),
                  style: AppTextStyles.bodySecondary,
                ),
              // BR-127: the suppliers, for the administrator. A child of
              // this route, so going back keeps the purchase (ADR-0013).
              if (state.mayManageSuppliers) ...[
                const Spacer(),
                OutlinedButton.icon(
                  onPressed: state.recording
                      ? null
                      : () => context.go('/purchases/suppliers'),
                  // Compact, so the title row grows as little as it can
                  // (ADR-0038).
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.local_shipping_outlined),
                  label: const Text(PurchasesStrings.suppliers),
                ),
              ],
            ],
          ),
          DocumentFields(
            type: state.documentType,
            number: state.documentNumber,
            onTypeChanged: (type) =>
                _bloc.add(PurchaseEvent.documentTypeChanged(type)),
            onNumberChanged: (number) =>
                _bloc.add(PurchaseEvent.documentNumberChanged(number)),
          ),
          SupplierPicker(
            suppliers: state.suppliers,
            supplier: state.supplier,
            failed: state.suppliersFailed,
            onChosen: state.recording
                ? null
                : (id) => _bloc.add(PurchaseEvent.supplierChosen(id)),
            mayCreate: state.mayManageSuppliers,
            onCreate: state.recording || state.savingSupplier
                ? null
                : _newSupplier,
          ),
          TextField(
            controller: _search,
            focusNode: _searchFocus,
            autofocus: true,
            // As the sale's field: on Windows a click anywhere else takes the
            // focus away, and after a question the next scan was lost. A click
            // on another field still moves it there.
            onTapOutside: (_) {},
            inputFormatters: [LengthLimitingTextInputFormatter(_searchLength)],
            decoration: const InputDecoration(
              hintText: PurchasesStrings.searchHint,
              prefixIcon: Icon(Icons.qr_code_scanner),
            ),
            onChanged: (text) => _bloc.add(PurchaseEvent.queryChanged(text)),
            onSubmitted: (_) => _bloc.add(const PurchaseEvent.querySubmitted()),
            // Without it, Enter would take the focus away after every scan.
            onEditingComplete: () {},
          ),
          if (state.message case final message?)
            Text(message, style: AppTextStyles.error),
          Expanded(
            child: Stack(
              children: [
                _Lines(state: state, onLineDone: _searchFocus.requestFocus),
                if (showResults && state.results.isNotEmpty)
                  Align(
                    alignment: Alignment.topCenter,
                    child: _Results(state: state),
                  ),
              ],
            ),
          ),
          // BR-32: the empties the lines carry, only when they carry some.
          if (state.handedRows case final rows when rows.isNotEmpty)
            HandedReturnablesSection(
              rows: rows,
              enabled: !state.recording,
              onCountChanged: (id, text) => _bloc.add(
                PurchaseEvent.handedCountChanged(
                  returnableProductId: id,
                  text: text,
                ),
              ),
              onAllHanded: () =>
                  _bloc.add(const PurchaseEvent.allHandedChosen()),
              onNoneHanded: () =>
                  _bloc.add(const PurchaseEvent.noneHandedChosen()),
              onLastSubmitted: _searchFocus.requestFocus,
            ),
          PurchaseTotalBar(
            total: state.total,
            totalError: state.totalError,
            onDiscard: _discard,
            onRecord: state.lines.isEmpty || state.recording
                ? null
                : () => _bloc.add(const PurchaseEvent.recordRequested()),
          ),
        ],
      ),
    );
  }
}

/// What the name filter found, over the lines so they do not jump while she
/// types.
class _Results extends StatelessWidget {
  const _Results({required this.state});

  final PurchaseWriting state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<PurchaseBloc>();
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.borderRadiusMd,
        border: Border.all(color: AppColors.borderStrong),
      ),
      child: ListView(
        shrinkWrap: true,
        children: [
          for (final (index, product) in state.results.indexed)
            ProductResultRow(
              product: product,
              isHighlighted: index == state.highlightedResult,
              onPicked: () => bloc.add(PurchaseEvent.resultPicked(product.id)),
            ),
        ],
      ),
    );
  }
}

class _Lines extends StatelessWidget {
  const _Lines({required this.state, required this.onLineDone});

  final PurchaseWriting state;

  /// Enter on a line's cost: back to the search field for the next scan.
  final VoidCallback onLineDone;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<PurchaseBloc>();
    if (state.lines.isEmpty) {
      return const Center(
        child: Text(
          PurchasesStrings.emptyPurchase,
          style: AppTextStyles.bodySecondary,
        ),
      );
    }
    return ListView(
      children: [
        for (final line in state.lines)
          PurchaseLineRow(
            key: ValueKey(line.key),
            line: line,
            errors: state.errorsOf(line),
            costAfter: state.costAfter(line.product.id),
            warnings: state.warningsOf(line.product.id),
            focus: state.focus?.key == line.key ? state.focus : null,
            onPackagingChosen: (id) => bloc.add(
              PurchaseEvent.linePackagingChosen(key: line.key, packagingId: id),
            ),
            onPacksChanged: (text) => bloc.add(
              PurchaseEvent.linePacksChanged(key: line.key, text: text),
            ),
            onCostChanged: (text) => bloc.add(
              PurchaseEvent.lineCostChanged(key: line.key, text: text),
            ),
            onRemoved: () => bloc.add(PurchaseEvent.lineRemoved(line.key)),
            onCostSubmitted: onLineDone,
          ),
      ],
    );
  }
}
