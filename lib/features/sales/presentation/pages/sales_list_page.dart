import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:licoreria_system/core/boleta/boleta_book.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/forms/text_limits.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/design_system/widgets/on_hidden.dart';
import 'package:licoreria_system/core/design_system/widgets/selection_list.dart';
import 'package:licoreria_system/core/di/injection.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/core/utils/submission.dart';
import 'package:licoreria_system/features/sales/constants/sales_strings.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale.dart';
import 'package:licoreria_system/features/sales/domain/entities/session_sales.dart';
import 'package:licoreria_system/features/sales/presentation/bloc/sales_list_bloc.dart';
import 'package:licoreria_system/features/sales/presentation/widgets/widgets.dart';

/// "Ventas" — F7: the open session's sales, each one's detail, and voiding.
/// Both roles see every sale; each voids only their own unless an
/// administrator (BR-110, decided 2026-12-11).
class SalesListPage extends StatelessWidget {
  const SalesListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          getIt<SalesListBloc>()..add(const SalesListEvent.started()),
      child: const SalesListPageBody(),
    );
  }
}

/// The screen without its `BlocProvider`, for widget tests.
class SalesListPageBody extends StatelessWidget {
  const SalesListPageBody({super.key});

  Future<void> _void(
    BuildContext context,
    Sale sale,
    int expectedCash, {
    VoidRetry? retry,
  }) async {
    final bloc = context.read<SalesListBloc>();
    final input = await showVoidSaleDialog(
      context,
      sale: sale,
      expectedCash: expectedCash,
      initialReason: retry?.reason ?? '',
      overdrawRefused: retry != null,
    );
    if (input == null) return;
    bloc.add(
      SalesListEvent.voidSubmitted(
        sale: sale,
        reason: input.reason,
        allowOverdraw: input.allowOverdraw,
      ),
    );
  }

  Future<void> _boleta(
    BuildContext context,
    Sale sale,
    BoletaBook? boletaBook,
  ) {
    final bloc = context.read<SalesListBloc>();
    return showBoletaDialog(
      context,
      sale: sale,
      boletaBook: boletaBook,
      onSubmit: (boleta) async {
        final settled = bloc.stream.settled(
          (state) => state is SalesListReady && state.isSavingBoleta,
          orElse: () => bloc.state,
        );
        bloc.add(SalesListEvent.boletaSubmitted(sale: sale, boleta: boleta));
        final state = await settled;
        if (state == null) return AppStrings.notAnswered;
        final refusal = state is SalesListReady ? state.errorMessage : null;
        // The dialog says it, so it leaves the screen behind.
        if (refusal != null) bloc.add(const SalesListEvent.messageDismissed());
        return refusal;
      },
    );
  }

  /// BR-77 refused the void at submit: the dialog opens again with her
  /// reason and the warning, so she confirms instead of starting over (PR
  /// #11 review, suggestion 5).
  void _reopenForOverdraw(BuildContext context, SalesListState state) {
    if (state is! SalesListReady) return;
    final retry = state.overdrawRetry;
    final sessionSales = state.sessionSales;
    if (retry == null || sessionSales == null) return;
    context.read<SalesListBloc>().add(
      const SalesListEvent.overdrawRetryShown(),
    );
    unawaited(
      _void(context, retry.sale, sessionSales.expectedCash, retry: retry),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // No bar of its own: the shell's dark bar names the tab (ADR-0013).
      body: OnHidden(
        onHidden: () => context.read<SalesListBloc>().add(
          const SalesListEvent.messageDismissed(),
        ),
        child: BlocConsumer<SalesListBloc, SalesListState>(
          listenWhen: (before, after) =>
              after is SalesListReady &&
              after.overdrawRetry != null &&
              (before is! SalesListReady ||
                  before.overdrawRetry != after.overdrawRetry),
          listener: _reopenForOverdraw,
          builder: (context, state) => switch (state) {
            SalesListLoading() => const SizedBox.shrink(),
            SalesListFailed(:final message) => Center(
              child: Text(message, style: AppTextStyles.error),
            ),
            final SalesListReady ready => switch (ready.sessionSales) {
              null => const _NoSession(),
              final SessionSales sessionSales => _List(
                state: ready,
                sessionSales: sessionSales,
                onVoid: (sale) =>
                    _void(context, sale, sessionSales.expectedCash),
                onBoleta: (sale) => _boleta(context, sale, ready.boletaBook),
              ),
            },
          },
        ),
      ),
    );
  }
}

class _NoSession extends StatelessWidget {
  const _NoSession();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: SizedBox(
        width: AppSpacing.formColumnWidth,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              SalesStrings.listNoSessionTitle,
              style: AppTextStyles.pageTitle,
            ),
            AppSpacing.verticalSm,
            Text(
              SalesStrings.listNoSessionHelp,
              style: AppTextStyles.bodySecondary,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _List extends StatelessWidget {
  const _List({
    required this.state,
    required this.sessionSales,
    required this.onVoid,
    required this.onBoleta,
  });

  final SalesListReady state;
  final SessionSales sessionSales;
  final ValueChanged<Sale> onVoid;
  final ValueChanged<Sale> onBoleta;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<SalesListBloc>();
    final sales = state.visibleSales;
    final selected = state.selected;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
            bloc.add(const SalesListEvent.selectionMoved(1)),
        const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
            bloc.add(const SalesListEvent.selectionMoved(-1)),
      },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: AppSpacing.pagePadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        SalesStrings.listTitle,
                        style: AppTextStyles.pageTitle,
                      ),
                      AppSpacing.verticalXxs,
                      Text(
                        _summary(sessionSales),
                        style: AppTextStyles.bodySecondary,
                      ),
                      AppSpacing.verticalMd,
                      TextField(
                        autofocus: true,
                        inputFormatters: TextLimits.wholeNumber,
                        decoration: const InputDecoration(
                          labelText: SalesStrings.searchNumberLabel,
                          prefixIcon: Icon(Icons.search),
                        ),
                        onChanged: (text) =>
                            bloc.add(SalesListEvent.queryChanged(text)),
                      ),
                      if (state.errorMessage case final message?) ...[
                        AppSpacing.verticalMd,
                        Text(message, style: AppTextStyles.error),
                      ] else if (state.notice case final notice?) ...[
                        AppSpacing.verticalMd,
                        Text(
                          notice,
                          style: AppTextStyles.body.copyWith(
                            color: AppColors.success,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const Divider(),
                Expanded(
                  child: sales.isEmpty
                      ? Padding(
                          padding: AppSpacing.pagePadding,
                          child: Text(
                            state.query.trim().isEmpty
                                ? SalesStrings.noSalesYet
                                : AppStrings.replace(
                                    SalesStrings.noSaleMatches,
                                    {'query': state.query.trim()},
                                  ),
                            style: AppTextStyles.bodySecondary,
                          ),
                        )
                      : SelectionList(
                          ids: [for (final s in sales) s.id],
                          selectedId: selected?.id,
                          placedBy: state.query,
                          itemBuilder: (index) {
                            final sale = sales[index];
                            return SaleListRow(
                              sale: sale,
                              isSelected: sale.id == selected?.id,
                              onTap: () => bloc.add(
                                SalesListEvent.saleSelected(sale.id),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
          SaleDetailPane(
            sale: selected,
            whyCannotVoid: selected == null
                ? null
                : state.whyCannotVoid(selected),
            isVoiding: state.isVoiding,
            onVoid: () {
              if (selected != null) onVoid(selected);
            },
            isSavingBoleta: state.isSavingBoleta,
            onBoleta: () {
              if (selected != null) onBoleta(selected);
            },
            isReprinting: state.isReprinting,
            onReprint: () {
              if (selected != null) {
                bloc.add(SalesListEvent.reprintRequested(selected));
              }
            },
          ),
        ],
      ),
    );
  }

  /// "12 ventas · S/ 340.00 · 1 anulada": revenue leaves the voided out
  /// (BR-102) and the deposits (BR-103), and says how many were voided.
  static String _summary(SessionSales sessionSales) {
    final count = sessionSales.completed.length;
    final total = Money.format(sessionSales.completedRevenue);
    final voided = sessionSales.sales.length - count;
    return [
      if (count == 1)
        AppStrings.replace(SalesStrings.listOne, {'total': total})
      else
        AppStrings.replace(SalesStrings.listMany, {
          'count': '$count',
          'total': total,
        }),
      if (voided == 1)
        SalesStrings.voidedOne
      else if (voided > 1)
        AppStrings.replace(SalesStrings.voidedMany, {'count': '$voided'}),
    ].join(AppStrings.detailSeparator);
  }
}
