import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/widgets/bar_alert_chip.dart';
import 'package:licoreria_system/features/backup/constants/backup_strings.dart';
import 'package:licoreria_system/features/backup/domain/entities/backup_status.dart';
import 'package:licoreria_system/features/backup/presentation/bloc/backup_bloc.dart';

/// The copies on the shell's dark bar — BR-125: nothing while all is well; a
/// corn chip when a copy failed, or when a week has gone by with none on a USB
/// stick. Both roles see it: the assistant can tell the administrator.
class BackupStatusChip extends StatelessWidget {
  const BackupStatusChip({required this.onOpen, super.key});

  /// Opens the Respaldo screen; `null` for the assistant, who has none
  /// (BR-113).
  final VoidCallback? onOpen;

  /// One at a time, the worst first: without the copy on this PC there is none
  /// for the stick either.
  static String? _labelOf(BackupStatus status) => switch (status) {
    BackupStatus(failure: _?) => BackupStrings.barFailed,
    BackupStatus(usbFailure: _?) => BackupStrings.barUsbFailed,
    BackupStatus(isUsbDue: true) => BackupStrings.barUsbDue,
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BackupBloc, BackupState>(
      builder: (context, state) {
        final label = switch (state) {
          BackupLoading() => null,
          BackupFailed() ||
          BackupReady(isStale: true) => BackupStrings.barFailed,
          BackupReady(:final status) => _labelOf(status),
        };
        if (label == null) return const SizedBox.shrink();
        return ExcludeFocus(
          child: Padding(
            padding: const EdgeInsets.only(right: AppSpacing.lg),
            child: InkWell(
              onTap: onOpen,
              child: BarAlertChip(child: Text(label)),
            ),
          ),
        );
      },
    );
  }
}
