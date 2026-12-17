import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/design_system/widgets/on_hidden.dart';
import 'package:licoreria_system/core/di/injection.dart';
import 'package:licoreria_system/core/utils/day_label.dart';
import 'package:licoreria_system/core/utils/submission.dart';
import 'package:licoreria_system/features/cash/constants/cash_strings.dart';
import 'package:licoreria_system/features/cash/domain/entities/cash_movement_type.dart';
import 'package:licoreria_system/features/cash/domain/entities/open_cash_session.dart';
import 'package:licoreria_system/features/cash/presentation/bloc/cash_session_bloc.dart';
import 'package:licoreria_system/features/cash/presentation/widgets/widgets.dart';

/// "Caja" — F6: open the session, record withdrawals and cash deposits, and
/// close with the count. Both roles use it (BR-110).
class CashPage extends StatelessWidget {
  const CashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          getIt<CashSessionBloc>()..add(const CashSessionEvent.opened()),
      child: const CashPageBody(),
    );
  }
}

/// The cash chip for the app bar, with its own BLoC — what the router hands
/// the catalog, which does not import this feature.
class CashStatusEntry extends StatelessWidget {
  const CashStatusEntry({this.offersToOpen = true, super.key});

  /// See [CashStatusChip.offersToOpen].
  final bool offersToOpen;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          getIt<CashSessionBloc>()..add(const CashSessionEvent.opened()),
      child: CashStatusChip(offersToOpen: offersToOpen),
    );
  }
}

/// The screen without its `BlocProvider`, for widget tests.
class CashPageBody extends StatelessWidget {
  const CashPageBody({this.now = DateTime.now, super.key});

  /// The clock, for tests of BR-76.
  final DateTime Function() now;

  Future<void> _open(BuildContext context) async {
    final bloc = context.read<CashSessionBloc>();
    final amount = await showOpenSessionDialog(context, afterSignIn: false);
    if (amount != null) bloc.add(CashSessionEvent.openingSubmitted(amount));
  }

  Future<void> _record(
    BuildContext context,
    OpenCashSession session,
    CashMovementType type,
  ) async {
    final bloc = context.read<CashSessionBloc>();
    final input = await showCashMovementDialog(
      context,
      type: type,
      expectedAmount: session.expectedAmount,
    );
    if (input == null) return;
    bloc.add(
      CashSessionEvent.movementSubmitted(
        type: type,
        amount: input.amount,
        reason: input.reason,
        allowOverdraw: input.allowOverdraw,
      ),
    );
  }

  Future<void> _close(BuildContext context, OpenCashSession session) {
    final bloc = context.read<CashSessionBloc>();
    return showCloseSessionDialog(
      context,
      session: session,
      onSubmit: (count) async {
        final settled = bloc.stream.settled(
          (state) => state is CashSessionReady && state.isSaving,
          orElse: () => bloc.state,
        );
        bloc.add(
          CashSessionEvent.closingSubmitted(
            countedAmount: count.countedAmount,
            notes: count.notes,
            consolidatedBoleta: count.consolidatedBoleta,
          ),
        );
        final state = await settled;
        if (state == null) return AppStrings.notAnswered;
        final refusal = state is CashSessionReady ? state.errorMessage : null;
        // The dialog says it, so it leaves the screen behind.
        if (refusal != null) {
          bloc.add(const CashSessionEvent.messageDismissed());
        }
        return refusal;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // No bar of its own: the shell's dark bar names the tab (ADR-0013).
      body: OnHidden(
        onHidden: () => context.read<CashSessionBloc>().add(
          const CashSessionEvent.messageDismissed(),
        ),
        child: BlocBuilder<CashSessionBloc, CashSessionState>(
          builder: (context, state) => switch (state) {
            CashSessionLoading() => const SizedBox.shrink(),
            CashSessionFailed(:final message) => Center(
              child: Text(message, style: AppTextStyles.error),
            ),
            CashSessionReady(
              :final session,
              :final hasClosedSession,
              :final isSaving,
              :final isReprinting,
              :final errorMessage,
              :final notice,
            ) =>
              Align(
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: AppSpacing.narrowPageWidth,
                  child: ListView(
                    padding: AppSpacing.pagePadding,
                    children: [
                      if (errorMessage != null) ...[
                        Text(errorMessage, style: AppTextStyles.error),
                        AppSpacing.verticalMd,
                      ] else if (notice != null) ...[
                        Text(notice, style: AppTextStyles.bodySecondary),
                        AppSpacing.verticalMd,
                      ],
                      if (session == null)
                        ..._closedView(
                          context,
                          hasClosedSession: hasClosedSession,
                          isSaving: isSaving,
                          isReprinting: isReprinting,
                        )
                      else
                        ..._openView(context, session, isSaving: isSaving),
                    ],
                  ),
                ),
              ),
          },
        ),
      ),
    );
  }

  List<Widget> _closedView(
    BuildContext context, {
    required bool hasClosedSession,
    required bool isSaving,
    required bool isReprinting,
  }) => [
    const Text(CashStrings.sessionClosed, style: AppTextStyles.pageTitle),
    AppSpacing.verticalSm,
    const Text(
      CashStrings.sessionClosedHelp,
      style: AppTextStyles.bodySecondary,
    ),
    AppSpacing.verticalLg,
    Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        FilledButton.icon(
          onPressed: isSaving ? null : () => _open(context),
          icon: const Icon(Icons.point_of_sale),
          label: Text(isSaving ? CashStrings.saving : CashStrings.openSession),
        ),
        // Once a session is open its screen is about today; the latest close
        // prints again only from here (BR-74, decided 2026-12-11).
        if (hasClosedSession)
          OutlinedButton.icon(
            onPressed: isSaving || isReprinting
                ? null
                : () => context.read<CashSessionBloc>().add(
                    const CashSessionEvent.closeReprintRequested(),
                  ),
            icon: const Icon(Icons.print_outlined),
            label: const Text(CashStrings.reprintClose),
          ),
      ],
    ),
  ];

  List<Widget> _openView(
    BuildContext context,
    OpenCashSession session, {
    required bool isSaving,
  }) {
    final isStale = session.isFromEarlierDay(now());
    final openedAt = DateTime.fromMillisecondsSinceEpoch(
      session.session.openedAt,
    );
    // What was done by hand, what was paid for external withdrawals (BR-63),
    // the tab payments (BR-83) and the voids (BR-24). A sale's own movement is
    // in its total, and in Ventas.
    final manual = session.movements
        .where(
          (m) =>
              CashMovementType.manual.contains(m.type) ||
              m.type == CashMovementType.externalWithdrawal ||
              m.type == CashMovementType.tabPayment ||
              m.type == CashMovementType.voidSale,
        )
        .toList();
    return [
      Text(
        isStale ? CashStrings.sessionFromEarlierDay : CashStrings.sessionOpen,
        style: AppTextStyles.pageTitle,
      ),
      AppSpacing.verticalXs,
      Text(
        AppStrings.replace(
          isStale ? CashStrings.openedOnBy : CashStrings.openedBy,
          {
            'date': DayLabel.numeric(openedAt),
            'time': DateFormat.Hm().format(openedAt),
            'name': session.nameOf(session.session.openedByUserId),
          },
        ),
        style: AppTextStyles.bodySecondary,
      ),
      if (isStale) ...[
        AppSpacing.verticalMd,
        Container(
          padding: AppSpacing.paddingMd,
          decoration: const BoxDecoration(
            color: AppColors.warningSurface,
            borderRadius: AppSpacing.borderRadiusMd,
          ),
          child: const Text(
            CashStrings.earlierDayHelp,
            style: AppTextStyles.body,
          ),
        ),
      ],
      AppSpacing.verticalLg,
      Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          OutlinedButton.icon(
            onPressed: isSaving || isStale
                ? null
                : () => _record(context, session, CashMovementType.withdrawal),
            icon: const Icon(Icons.remove),
            label: const Text(CashStrings.recordWithdrawal),
          ),
          OutlinedButton.icon(
            onPressed: isSaving || isStale
                ? null
                : () => _record(context, session, CashMovementType.cashDeposit),
            icon: const Icon(Icons.add),
            label: const Text(CashStrings.recordDeposit),
          ),
          FilledButton.icon(
            onPressed: isSaving ? null : () => _close(context, session),
            icon: const Icon(Icons.lock_outline),
            label: Text(
              isSaving ? CashStrings.saving : CashStrings.closeSession,
            ),
          ),
        ],
      ),
      AppSpacing.verticalLg,
      CashSummary(
        session: session,
        // The money that comes in has its own place: each sale is in Ventas.
        onSeeSales: () => context.go('/sales'),
      ),
      AppSpacing.verticalLg,
      const Text(CashStrings.movementsTitle, style: AppTextStyles.sectionTitle),
      AppSpacing.verticalXxs,
      const Text(CashStrings.movementsHelp, style: AppTextStyles.caption),
      AppSpacing.verticalSm,
      if (manual.isEmpty)
        const Text(CashStrings.noMovements, style: AppTextStyles.bodySecondary)
      else
        for (final movement in manual.reversed) ...[
          CashMovementRow(
            movement: movement,
            userName: session.nameOf(movement.userId),
            receiptNumber: session.receiptNumbers[movement.saleId],
            tabCustomerName: session.tabCustomerNames[movement.tabMovementId],
          ),
          const Divider(),
        ],
    ];
  }
}
