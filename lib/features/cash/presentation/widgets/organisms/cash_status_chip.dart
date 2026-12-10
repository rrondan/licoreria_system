import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/utils/money.dart';
import 'package:licoreria_system/features/cash/constants/cash_strings.dart';
import 'package:licoreria_system/features/cash/presentation/bloc/cash_session_bloc.dart';
import 'package:licoreria_system/features/cash/presentation/widgets/organisms/open_session_dialog.dart';

/// The cash session in the app bar: closed, open with its expected cash, or
/// left open from an earlier day. A tap opens the cash screen.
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
        final (label, icon, color) = switch (state) {
          CashSessionReady(:final session?)
              when session.isFromEarlierDay(widget.now()) =>
            (
              CashStrings.sessionFromEarlierDay,
              Icons.warning_amber_outlined,
              AppColors.warning,
            ),
          CashSessionReady(:final session?) => (
            '${CashStrings.sessionOpen} · '
                '${Money.format(session.expectedAmount)}',
            Icons.point_of_sale,
            AppColors.success,
          ),
          CashSessionReady() => (
            CashStrings.sessionClosed,
            Icons.lock_outline,
            AppColors.textSecondary,
          ),
          _ => (
            CashStrings.cashTitle,
            Icons.point_of_sale,
            AppColors.textMuted,
          ),
        };
        return ActionChip(
          avatar: Icon(icon, color: color),
          label: Text(label),
          onPressed: () => context.go('/cash'),
        );
      },
    );
  }
}
