import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:licoreria_system/core/di/injection.dart';
import 'package:licoreria_system/features/backup/presentation/bloc/backup_bloc.dart';
import 'package:licoreria_system/features/backup/presentation/widgets/widgets.dart';

/// The copies' place on the shell's dark bar, with its own bloc — what the
/// router hands `AppShell` as `backupStatus`.
class BackupStatusEntry extends StatelessWidget {
  const BackupStatusEntry({required this.onOpen, super.key});

  /// `null` for the assistant (BR-126).
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<BackupBloc>()..add(const BackupEvent.opened()),
      child: BackupStatusChip(onOpen: onOpen),
    );
  }
}
