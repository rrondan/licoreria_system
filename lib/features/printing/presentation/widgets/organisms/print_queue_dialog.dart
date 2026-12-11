import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/features/printing/constants/printing_strings.dart';
import 'package:licoreria_system/features/printing/presentation/bloc/print_queue_bloc.dart';
import 'package:licoreria_system/features/printing/presentation/widgets/molecules/print_job_row.dart';

/// The receipts not printed yet, from the dark bar's chip: each with why,
/// "Descartar" for one nobody needs, and "Reintentar todos".
Future<void> showPrintQueueDialog(BuildContext context) {
  final bloc = context.read<PrintQueueBloc>();
  return showDialog<void>(
    context: context,
    builder: (_) =>
        BlocProvider.value(value: bloc, child: const _PrintQueueDialog()),
  );
}

class _PrintQueueDialog extends StatelessWidget {
  const _PrintQueueDialog();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PrintQueueBloc, PrintQueueState>(
      builder: (context, state) {
        final bloc = context.read<PrintQueueBloc>();
        final jobs = switch (state) {
          PrintQueueReady(:final jobs) => jobs,
          _ => const <Never>[],
        };
        final message = switch (state) {
          PrintQueueReady(:final errorMessage) => errorMessage,
          PrintQueueFailed(:final message) => message,
          PrintQueueLoading() => null,
        };
        return AlertDialog(
          title: const Text(PrintingStrings.queueTitle),
          content: SizedBox(
            width: AppSpacing.printQueueDialogWidth,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  jobs.isEmpty
                      ? PrintingStrings.queueEmpty
                      : PrintingStrings.queueHelp,
                  style: AppTextStyles.bodySecondary,
                ),
                if (message != null) ...[
                  AppSpacing.verticalSm,
                  Text(message, style: AppTextStyles.error),
                ],
                AppSpacing.verticalMd,
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final job in jobs)
                        PrintJobRow(
                          key: ValueKey(job.id),
                          job: job,
                          onDiscard: () => bloc.add(
                            PrintQueueEvent.discardRequested(job.id),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(PrintingStrings.close),
            ),
            if (jobs.isNotEmpty)
              FilledButton(
                onPressed: () =>
                    bloc.add(const PrintQueueEvent.retryRequested()),
                child: const Text(PrintingStrings.retryAll),
              ),
          ],
        );
      },
    );
  }
}
