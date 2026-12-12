import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:licoreria_system/core/di/injection.dart';
import 'package:licoreria_system/features/printing/presentation/bloc/print_queue_bloc.dart';
import 'package:licoreria_system/features/printing/presentation/widgets/widgets.dart';

/// The print queue's place on the shell's dark bar, with its own bloc — what
/// the router hands `AppShell` as `printStatus`, like the cash session's.
class PrintStatusEntry extends StatelessWidget {
  const PrintStatusEntry({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          getIt<PrintQueueBloc>()..add(const PrintQueueEvent.opened()),
      child: const PrintStatusChip(),
    );
  }
}
