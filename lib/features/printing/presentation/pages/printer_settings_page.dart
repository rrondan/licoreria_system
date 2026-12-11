import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:licoreria_system/core/design_system/theme/app_spacing.dart';
import 'package:licoreria_system/core/design_system/theme/app_text_styles.dart';
import 'package:licoreria_system/core/di/injection.dart';
import 'package:licoreria_system/features/printing/constants/printing_strings.dart';
import 'package:licoreria_system/features/printing/presentation/bloc/printer_settings_bloc.dart';
import 'package:licoreria_system/features/printing/presentation/widgets/widgets.dart';

/// Impresora — F10 steps 2 and 3, for the administrator (BR-110): the
/// receipt printer among Windows' own, and a test page on it. Reached from
/// the user menu; the router shows "Necesita al administrador" instead for
/// an assistant.
class PrinterSettingsPage extends StatelessWidget {
  const PrinterSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          getIt<PrinterSettingsBloc>()
            ..add(const PrinterSettingsEvent.opened()),
      child: const PrinterSettingsPageBody(),
    );
  }
}

/// The screen without its `BlocProvider`, for widget tests.
class PrinterSettingsPageBody extends StatelessWidget {
  const PrinterSettingsPageBody({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<PrinterSettingsBloc>();
    return Scaffold(
      appBar: AppBar(
        title: const Text(PrintingStrings.printerTitle),
        actions: [
          TextButton.icon(
            onPressed: () => bloc.add(const PrinterSettingsEvent.opened()),
            icon: const Icon(Icons.refresh),
            label: const Text(PrintingStrings.refresh),
          ),
          AppSpacing.horizontalXl,
        ],
      ),
      body: BlocBuilder<PrinterSettingsBloc, PrinterSettingsState>(
        builder: (context, state) => Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: AppSpacing.narrowPageWidth,
            child: ListView(
              padding: AppSpacing.pagePadding,
              children: [
                const Text(
                  PrintingStrings.printerHelp,
                  style: AppTextStyles.bodySecondary,
                ),
                AppSpacing.verticalLg,
                ...switch (state) {
                  PrinterSettingsLoading() => const [
                    Text(
                      PrintingStrings.loadingPrinters,
                      style: AppTextStyles.bodySecondary,
                    ),
                  ],
                  PrinterSettingsFailed(:final message) => [
                    Text(message, style: AppTextStyles.error),
                  ],
                  PrinterSettingsReady() => _ready(bloc, state),
                },
              ],
            ),
          ),
        ),
      ),
    );
  }

  static List<Widget> _ready(
    PrinterSettingsBloc bloc,
    PrinterSettingsReady state,
  ) {
    final message = state.errorMessage ?? state.notice;
    return [
      const Text(
        PrintingStrings.installedPrinters,
        style: AppTextStyles.sectionTitle,
      ),
      AppSpacing.verticalSm,
      if (state.printers.isEmpty)
        const Text(
          PrintingStrings.noInstalledPrinters,
          style: AppTextStyles.bodySecondary,
        ),
      for (final name in state.printers) ...[
        PrinterRow(
          key: ValueKey(name),
          name: name,
          isSelected: name == state.selected,
          onSelected: () =>
              bloc.add(PrinterSettingsEvent.printerSelected(name)),
        ),
        const Divider(),
      ],
      AppSpacing.verticalLg,
      if (state.selected == null)
        const Text(
          PrintingStrings.noPrinterSelected,
          style: AppTextStyles.bodySecondary,
        )
      else
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            onPressed: state.isPrinting
                ? null
                : () =>
                      bloc.add(const PrinterSettingsEvent.testPrintRequested()),
            icon: const Icon(Icons.receipt_long_outlined),
            label: Text(
              state.isPrinting
                  ? PrintingStrings.printingTest
                  : PrintingStrings.printTest,
            ),
          ),
        ),
      if (message != null) ...[
        AppSpacing.verticalMd,
        Text(
          message,
          style: state.errorMessage != null
              ? AppTextStyles.error
              : AppTextStyles.bodySecondary,
        ),
      ],
    ];
  }
}
