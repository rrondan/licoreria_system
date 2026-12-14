import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/design_system/widgets/on_hidden.dart';
import 'package:licoreria_system/core/di/injection.dart';
import 'package:licoreria_system/features/backup/constants/backup_strings.dart';
import 'package:licoreria_system/features/backup/presentation/bloc/backup_bloc.dart';
import 'package:licoreria_system/features/backup/presentation/widgets/widgets.dart';

/// Respaldo — BR-123 to BR-126, for the administrator: when the last copies
/// were made, and making one now, here or on a USB stick. Reached from the user
/// menu; the router shows "Necesita al administrador" instead for an assistant.
class BackupPage extends StatelessWidget {
  const BackupPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<BackupBloc>()..add(const BackupEvent.opened()),
      child: const BackupPageBody(),
    );
  }
}

/// The screen without its `BlocProvider`, for widget tests.
class BackupPageBody extends StatelessWidget {
  const BackupPageBody({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<BackupBloc>();
    return Scaffold(
      appBar: AppBar(title: const Text(BackupStrings.title)),
      body: OnHidden(
        onHidden: () => bloc.add(const BackupEvent.messageDismissed()),
        child: BlocBuilder<BackupBloc, BackupState>(
          builder: (context, state) => Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: AppSpacing.narrowPageWidth,
              child: ListView(
                padding: AppSpacing.pagePadding,
                children: [
                  const Text(
                    BackupStrings.help,
                    style: AppTextStyles.bodySecondary,
                  ),
                  AppSpacing.verticalLg,
                  ...switch (state) {
                    BackupLoading() => const [
                      Text(
                        BackupStrings.loading,
                        style: AppTextStyles.bodySecondary,
                      ),
                    ],
                    BackupFailed(:final message) => [
                      Text(message, style: AppTextStyles.error),
                    ],
                    BackupReady() => _ready(bloc, state),
                  },
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static List<Widget> _ready(BackupBloc bloc, BackupReady state) {
    final status = state.status;
    final isRunning = state.running != null;
    return [
      LastCopyRow(
        label: BackupStrings.lastCopy,
        copiedAt: status.lastCopyAt,
        problem: state.isStale
            ? BackupStrings.loadFailed
            // The buttons' own answer says it below.
            : (state.errorMessage == null ? status.failure : null),
      ),
      LastCopyRow(
        label: BackupStrings.lastUsbCopy,
        copiedAt: status.lastUsbCopyAt,
        problem:
            (state.errorMessage == null ? status.usbFailure : null) ??
            (status.isUsbDue ? BackupStrings.usbDueHelp : null),
      ),
      AppSpacing.verticalMd,
      Wrap(
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.md,
        children: [
          FilledButton.icon(
            onPressed: isRunning
                ? null
                : () => bloc.add(const BackupEvent.usbCopyRequested()),
            icon: const Icon(Icons.usb),
            label: const Text(BackupStrings.copyToUsb),
          ),
          OutlinedButton.icon(
            onPressed: isRunning
                ? null
                : () => bloc.add(const BackupEvent.copyRequested()),
            icon: const Icon(Icons.save_outlined),
            label: const Text(BackupStrings.copyNow),
          ),
          TextButton.icon(
            onPressed: () => bloc.add(const BackupEvent.folderRequested()),
            icon: const Icon(Icons.folder_open_outlined),
            label: const Text(BackupStrings.openFolder),
          ),
        ],
      ),
      if (state.drives.isNotEmpty) ...[
        AppSpacing.verticalLg,
        const Text(BackupStrings.chooseDrive, style: AppTextStyles.bodyStrong),
        for (final drive in state.drives)
          UsbDriveRow(
            key: ValueKey(drive.root),
            drive: drive,
            onChosen: () => bloc.add(BackupEvent.driveChosen(drive)),
          ),
      ],
      ..._message(state),
      AppSpacing.verticalXl,
      const Text(BackupStrings.usbHelp, style: AppTextStyles.bodySecondary),
      AppSpacing.verticalSm,
      const Text(BackupStrings.privacy, style: AppTextStyles.bodySecondary),
    ];
  }

  static List<Widget> _message(BackupReady state) {
    final (message, style) = switch (state) {
      BackupReady(running: BackupTask.toUsb) => (
        BackupStrings.copyingToUsb,
        AppTextStyles.bodyStrong,
      ),
      BackupReady(running: BackupTask.toFolder) => (
        BackupStrings.copying,
        AppTextStyles.bodyStrong,
      ),
      BackupReady(:final errorMessage?) => (errorMessage, AppTextStyles.error),
      BackupReady(:final notice?) => (notice, AppTextStyles.bodyStrong),
      _ => (null, AppTextStyles.body),
    };
    if (message == null) return const [];
    return [AppSpacing.verticalMd, Text(message, style: style)];
  }
}
