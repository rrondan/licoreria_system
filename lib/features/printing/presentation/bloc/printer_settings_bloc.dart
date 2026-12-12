import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/printing/constants/printing_strings.dart';
import 'package:licoreria_system/features/printing/domain/repositories/printer_repository.dart';

part 'printer_settings_bloc.freezed.dart';
part 'printer_settings_event.dart';
part 'printer_settings_state.dart';

/// The Impresora screen — F10 steps 2 and 3: pick the receipt printer among
/// Windows' own, and print a test page on it.
@injectable
class PrinterSettingsBloc
    extends Bloc<PrinterSettingsEvent, PrinterSettingsState> {
  PrinterSettingsBloc(this._printer)
    : super(const PrinterSettingsState.loading()) {
    on<PrinterSettingsOpened>(_onOpened);
    on<PrinterSettingsPrinterSelected>(_onPrinterSelected);
    on<PrinterSettingsTestPrintRequested>(_onTestPrintRequested);
  }

  final PrinterRepository _printer;

  /// Also "Actualizar": a printer plugged in after the screen opened.
  Future<void> _onOpened(
    PrinterSettingsOpened event,
    Emitter<PrinterSettingsState> emit,
  ) async {
    final installed = await _printer.installedPrinters();
    final selected = await _printer.selectedPrinter();
    switch ((installed, selected)) {
      case (Success(data: final printers), Success(data: final name)):
        emit(PrinterSettingsState.ready(printers: printers, selected: name));
      case (Error(:final error), _) || (_, Error(:final error)):
        emit(PrinterSettingsState.failed(error.message));
    }
  }

  Future<void> _onPrinterSelected(
    PrinterSettingsPrinterSelected event,
    Emitter<PrinterSettingsState> emit,
  ) async {
    final current = state;
    if (current is! PrinterSettingsReady) return;
    final result = await _printer.selectPrinter(event.name);
    emit(switch (result) {
      Success() => current.copyWith(
        selected: event.name,
        errorMessage: null,
        notice: null,
      ),
      Error(:final error) => current.copyWith(
        errorMessage: error.message,
        notice: null,
      ),
    });
  }

  Future<void> _onTestPrintRequested(
    PrinterSettingsTestPrintRequested event,
    Emitter<PrinterSettingsState> emit,
  ) async {
    final current = state;
    if (current is! PrinterSettingsReady || current.isPrinting) return;
    emit(current.copyWith(isPrinting: true, errorMessage: null, notice: null));
    final result = await _printer.printTestPage();
    emit(switch (result) {
      Success() => current.copyWith(
        isPrinting: false,
        errorMessage: null,
        notice: AppStrings.replace(PrintingStrings.testSent, {
          'name': current.selected ?? '',
        }),
      ),
      Error(:final error) => current.copyWith(
        isPrinting: false,
        errorMessage: error.message,
        notice: null,
      ),
    });
  }
}
