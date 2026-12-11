import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/utils/business_day.dart';
import 'package:licoreria_system/core/utils/day_label.dart';
import 'package:licoreria_system/features/cash/constants/cash_strings.dart';
import 'package:licoreria_system/features/cash/domain/entities/open_cash_session.dart';
import 'package:licoreria_system/features/cash/presentation/bloc/cash_session_bloc.dart';
import 'package:licoreria_system/features/cash/presentation/widgets/organisms/open_session_dialog.dart';

/// The cash session on the shell's dark bar (ADR-0013, 2026-12-10): "Caja
/// abierta · hoy" in n100 when all is well; a corn chip when it is not, "Sin
/// caja abierta" or "Caja de ayer" (the day itself when it is older). Corn is
/// the chip's fill, never text (ADR-0037). A tap opens the Caja tab.
///
/// It also asks, **once per sign-in**, what F6 asks on start (BR-75, BR-76):
/// with no open session it offers to open one, and she may say "Ahora no";
/// with a session from an earlier business day it leads her to close it. Once
/// per sign-in because this widget lives as long as the signed-in catalog: the
/// sign-in screen replaces it, and the next sign-in builds a new one.
class CashStatusChip extends StatefulWidget {
  const CashStatusChip({this.now = DateTime.now, super.key});

  /// The clock, for tests of BR-76.
  final DateTime Function() now;

  @override
  State<CashStatusChip> createState() => _CashStatusChipState();
}

class _CashStatusChipState extends State<CashStatusChip> {
  bool _asked = false;

  Future<void> _askOnce(BuildContext context, CashSessionState state) async {
    if (_asked || state is! CashSessionReady) return;
    _asked = true;
    final bloc = context.read<CashSessionBloc>();
    final session = state.session;

    if (session == null) {
      final amount = await showOpenSessionDialog(context, afterSignIn: true);
      if (amount != null) bloc.add(CashSessionEvent.openingSubmitted(amount));
      return;
    }
    if (session.isFromEarlierDay(widget.now())) {
      final router = GoRouter.of(context);
      final goToClose = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text(CashStrings.sessionFromEarlierDay),
          content: const Text(CashStrings.earlierDayHelp),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text(CashStrings.notNow),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text(CashStrings.goToClose),
            ),
          ],
        ),
      );
      if (goToClose ?? false) router.go('/cash');
    }
  }

  /// "Caja de ayer" only when it is; "Caja del 7 dic." otherwise.
  static String _earlierDayLabel(OpenCashSession session, DateTime now) {
    final openedAt = session.session.openedAt;
    final cutoff = session.cutoffMinutes;
    final behind = BusinessDay.daysBetween(
      openedAt,
      now.millisecondsSinceEpoch,
      cutoffMinutes: cutoff,
    );
    if (behind == 1) return CashStrings.barYesterday;
    return AppStrings.replace(CashStrings.barEarlierDay, {
      'day': DayLabel.short(BusinessDay.of(openedAt, cutoffMinutes: cutoff)),
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CashSessionBloc, CashSessionState>(
      listenWhen: (previous, current) =>
          current is CashSessionReady &&
          (!_asked ||
              (previous is CashSessionReady &&
                  (current.errorMessage != previous.errorMessage ||
                      current.notice != previous.notice))),
      listener: (context, state) {
        if (!_asked) {
          _askOnce(context, state);
          return;
        }
        // What came of opening from the question above, which has no screen
        // of its own to show it on.
        if (state case CashSessionReady(:final errorMessage, :final notice)) {
          final message = errorMessage ?? notice;
          if (message != null) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(message)));
          }
        }
      },
      builder: (context, state) {
        final now = widget.now();
        final content = switch (state) {
          CashSessionReady(:final session?)
              when session.isFromEarlierDay(now) =>
            _CornChip(_earlierDayLabel(session, now)),
          CashSessionReady(session: _?) => Text(
            CashStrings.barSessionToday,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textOnDark,
            ),
          ),
          CashSessionReady() => const _CornChip(CashStrings.barNoSession),
          _ => const SizedBox.shrink(),
        };
        return ExcludeFocus(
          child: InkWell(
            onTap: () => context.go('/cash'),
            borderRadius: AppSpacing.borderRadiusSm,
            child: Padding(
              padding: AppSpacing.horizontalPaddingXs,
              child: content,
            ),
          ),
        );
      },
    );
  }
}

/// Corn under n900 text, 11/700: the bar's warning (n900 on corn, 10.2:1).
class _CornChip extends StatelessWidget {
  const _CornChip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: AppSpacing.chipHeight,
      padding: AppSpacing.horizontalPaddingSm,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.corn,
        borderRadius: AppSpacing.borderRadiusSm,
      ),
      child: Text(
        label,
        style: AppTextStyles.badge.copyWith(color: AppColors.n900),
      ),
    );
  }
}
