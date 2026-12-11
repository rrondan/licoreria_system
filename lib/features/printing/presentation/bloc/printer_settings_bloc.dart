import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:licoreria_system/core/constants/app_strings.dart';
import 'package:licoreria_system/core/usecase/usecase.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/printing/constants/printing_strings.dart';
import 'package:licoreria_system/features/printing/domain/repositories/printer_repository.dart';
import 'package:licoreria_system/features/printing/domain/usecases/print_test_page_usecase.dart';
import 'package:licoreria_system/features/printing/domain/usecases/select_printer_usecase.dart';

part 'printer_settings_bloc.freezed.dart';
part 'printer_settings_event.dart';
part 'printer_settings_state.dart';

/// The Impresora screen — F10 steps 2 and 3: pick the receipt printer among
/// Windows' own, and print a test page on it.
@injectable
class PrinterSettingsBloc
    extends Bloc<PrinterSettingsEvent, PrinterSettingsState> {
  PrinterSettingsBloc(this._printer, this._selectPrinter, this._printTestPage)
    : super(const PrinterSettingsState.loading()) {
    on<PrinterSettingsOpened>(_onOpened);
    on<PrinterSettingsPrinterSelected>(_onPrinterSelected);
    on<PrinterSettingsTestPrintRequested>(_onTestPrintRequested);
  }

  final PrinterRepository _printer;
  final SelectPrinterUseCase _selectPrinter;
  final PrintTestPageUseCase _printTestPage;

  /// Also "Actualizar": a printer plugged in after the screen opened. When
  /// only the choice cannot be read, the list still shows, with the reason:
  /// picking one again is what mends it (PR #12 review, 11).
  Future<void> _onOpened(
    PrinterSettingsOpened event,
    Emitter<PrinterSettingsState> emit,
  ) async {
    final installed = await _printer.installedPrinters();
    final selected = await _printer.selectedPrinter();
    emit(switch ((installed, selected)) {
      (Error(:final error), _) => PrinterSettingsState.failed(error.message),
      (Success(data: final printers), Success(data: final name)) =>
        PrinterSettingsState.ready(printers: printers, selected: name),
      (Success(data: final printers), Error(:final error)) =>
        PrinterSettingsState.ready(
          printers: printers,
          selected: null,
          errorMessage: error.message,
        ),
    });
  }

  Future<void> _onPrinterSelected(
    PrinterSettingsPrinterSelected event,
    Emitter<PrinterSettingsState> emit,
  ) async {
    if (state is! PrinterSettingsReady) return;
    final result = await _selectPrinter(event.name);
    // Read after the wait: a test print may have started or ended meanwhile
    // (PR #12 review, 9). The same below.
    final current = state;
    if (current is! PrinterSettingsReady) return;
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
    final before = state;
    if (before is! PrinterSettingsReady || before.isPrinting) return;
    emit(before.copyWith(isPrinting: true, errorMessage: null, notice: null));
    final result = await _printTestPage(const NoParams());
    final current = state;
    if (current is! PrinterSettingsReady) return;
    emit(switch (result) {
      Success() => current.copyWith(
        isPrinting: false,
        errorMessage: null,
        notice: AppStrings.replace(PrintingStrings.testSent, {
          'name': before.selected ?? '',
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
