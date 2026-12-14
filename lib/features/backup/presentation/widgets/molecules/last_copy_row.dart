import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/utils/day_label.dart';
import 'package:licoreria_system/features/backup/constants/backup_strings.dart';

/// When the last copy of one kind was made, and what is wrong with it, if
/// anything.
class LastCopyRow extends StatelessWidget {
  const LastCopyRow({
    required this.label,
    required this.copiedAt,
    this.problem,
    super.key,
  });

  final String label;

  /// `null` when there is none yet.
  final DateTime? copiedAt;
  final String? problem;

  static String _whenOf(DateTime at) => AppStrings.replace(
    BackupStrings.dayAndTime,
    {'day': DayLabel.long(at), 'time': DateFormat.Hm().format(at)},
  );

  @override
  Widget build(BuildContext context) {
    final at = copiedAt;
    return Padding(
      padding: AppSpacing.verticalPaddingSm,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTextStyles.label),
          AppSpacing.verticalXxs,
          Text(
            at == null ? BackupStrings.never : _whenOf(at),
            style: AppTextStyles.bodyStrong,
          ),
          if (problem case final problem?) ...[
            AppSpacing.verticalXxs,
            Text(problem, style: AppTextStyles.error),
          ],
        ],
      ),
    );
  }
}
