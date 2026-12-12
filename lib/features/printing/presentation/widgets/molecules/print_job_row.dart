import 'package:flutter/material.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/features/printing/constants/printing_strings.dart';
import 'package:licoreria_system/features/printing/domain/entities/print_job.dart';
import 'package:licoreria_system/features/printing/domain/entities/print_job_status.dart';
import 'package:licoreria_system/features/printing/domain/entities/print_job_type.dart';

/// One receipt in the queue: which, how it stands, why it did not print, and
/// "Descartar".
class PrintJobRow extends StatelessWidget {
  const PrintJobRow({required this.job, required this.onDiscard, super.key});

  final PrintJob job;
  final VoidCallback onDiscard;

  @visibleForTesting
  static String titleOf(PrintJob job) {
    final number = (job.receiptNumber ?? 0).toString().padLeft(6, '0');
    return switch (job.type) {
      PrintJobType.saleReceipt => AppStrings.replace(
        PrintingStrings.jobSaleReceipt,
        {'number': number},
      ),
      PrintJobType.reprint => AppStrings.replace(PrintingStrings.jobReprint, {
        'number': number,
      }),
      PrintJobType.sessionClose => PrintingStrings.jobSessionClose,
    };
  }

  @visibleForTesting
  static String statusOf(PrintJob job) => switch (job.status) {
    PrintJobStatus.failed => PrintingStrings.jobFailed,
    PrintJobStatus.pending when job.attempts > 0 => AppStrings.replace(
      PrintingStrings.jobRetrying,
      {
        'attempt': '${job.attempts + 1}',
        'max': '${PrintJob.maxAutomaticAttempts}',
      },
    ),
    _ => PrintingStrings.jobPending,
  };

  @override
  Widget build(BuildContext context) {
    final error = job.lastError;
    return Padding(
      padding: AppSpacing.verticalPaddingSm,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titleOf(job), style: AppTextStyles.bodyStrong),
                Text(statusOf(job), style: AppTextStyles.bodySecondary),
                if (error != null) Text(error, style: AppTextStyles.error),
              ],
            ),
          ),
          AppSpacing.horizontalMd,
          TextButton(
            onPressed: onDiscard,
            child: const Text(PrintingStrings.discard),
          ),
        ],
      ),
    );
  }
}
