import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_colors.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/features/printing/constants/printing_strings.dart';
import 'package:licoreria_system/features/printing/presentation/bloc/print_queue_bloc.dart';
import 'package:licoreria_system/features/printing/presentation/widgets/atoms/bar_alert_chip.dart';
import 'package:licoreria_system/features/printing/presentation/widgets/organisms/print_queue_dialog.dart';

/// The print queue on the shell's dark bar (decided 2026-12-11): nothing at
/// all while every receipt prints; a corn chip, "2 tickets sin imprimir ·
/// Reintentar", once one does not — and it stays until it does (BR-91). The
/// count opens the queue; "Reintentar" sends the failed ones again.
class PrintStatusChip extends StatelessWidget {
  const PrintStatusChip({super.key});

  static String _labelOf(int count) => count == 1
      ? PrintingStrings.barOneUnprinted
      : AppStrings.replace(PrintingStrings.barManyUnprinted, {
          'count': '$count',
        });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PrintQueueBloc, PrintQueueState>(
      builder: (context, state) {
        final style = AppTextStyles.badge.copyWith(color: AppColors.n900);
        final label = switch (state) {
          PrintQueueFailed(:final message) => message,
          _ when state.needingAttention.isNotEmpty => _labelOf(
            state.needingAttention.length,
          ),
          _ => null,
        };
        if (label == null) return const SizedBox.shrink();
        return ExcludeFocus(
          child: Padding(
            padding: const EdgeInsets.only(right: AppSpacing.lg),
            child: BarAlertChip(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  InkWell(
                    onTap: () => showPrintQueueDialog(context),
                    child: Text(label, style: style),
                  ),
                  if (state is PrintQueueReady) ...[
                    Text(AppStrings.detailSeparator, style: style),
                    InkWell(
                      onTap: () => context.read<PrintQueueBloc>().add(
                        const PrintQueueEvent.retryRequested(),
                      ),
                      child: Text(
                        PrintingStrings.retry,
                        style: style.copyWith(
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
