import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/printing/presentation/bloc/printer_settings_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/printing_mocks.dart';

/// The Impresora screen — F10 steps 2 and 3.
void main() {
  late MockPrinterRepository printer;

  const paperOut = AppError.hardware(
    message: 'La impresora no tiene papel.',
    code: 'printer-status',
    context: null,
  );
  const ready = PrinterSettingsReady(
    printers: ['EPSON', 'PDF'],
    selected: 'EPSON',
  );

  setUp(() => printer = MockPrinterRepository());

  PrinterSettingsBloc build() => PrinterSettingsBloc(printer);

  blocTest<PrinterSettingsBloc, PrinterSettingsState>(
    'should list Windows\' printers and the one in use',
    build: build,
    setUp: () {
      when(printer.installedPrinters)
          .thenAnswer((_) async => const Success(['EPSON', 'PDF']));
      when(printer.selectedPrinter)
          .thenAnswer((_) async => const Success('EPSON'));
    },
    act: (bloc) => bloc.add(const PrinterSettingsEvent.opened()),
    expect: () => [ready],
  );

  blocTest<PrinterSettingsBloc, PrinterSettingsState>(
    'printers that cannot be listed say why',
    build: build,
    setUp: () {
      when(printer.installedPrinters).thenAnswer(
        (_) async => const Error(
          AppError.hardware(message: 'no', code: null, context: null),
        ),
      );
      when(printer.selectedPrinter)
          .thenAnswer((_) async => const Success(null));
    },
    act: (bloc) => bloc.add(const PrinterSettingsEvent.opened()),
    expect: () => [const PrinterSettingsState.failed('no')],
  );

  blocTest<PrinterSettingsBloc, PrinterSettingsState>(
    '"Usar esta" keeps her choice',
    build: build,
    seed: () => ready,
    setUp: () =>
        when(() => printer.selectPrinter(any()))
            .thenAnswer((_) async => const Success(null)),
    act: (bloc) => bloc.add(const PrinterSettingsEvent.printerSelected('PDF')),
    expect: () => [ready.copyWith(selected: 'PDF')],
  );

  blocTest<PrinterSettingsBloc, PrinterSettingsState>(
    '"Imprimir prueba" says where it went',
    build: build,
    seed: () => ready,
    setUp: () =>
        when(printer.printTestPage)
            .thenAnswer((_) async => const Success(null)),
    act: (bloc) => bloc.add(const PrinterSettingsEvent.testPrintRequested()),
    expect: () => [
      ready.copyWith(isPrinting: true),
      ready.copyWith(notice: 'Prueba enviada a EPSON.'),
    ],
  );

  blocTest<PrinterSettingsBloc, PrinterSettingsState>(
    'BR-91: a test page the printer refuses says why',
    build: build,
    seed: () => ready,
    setUp: () =>
        when(printer.printTestPage)
            .thenAnswer((_) async => const Error(paperOut)),
    act: (bloc) => bloc.add(const PrinterSettingsEvent.testPrintRequested()),
    expect: () => [
      ready.copyWith(isPrinting: true),
      ready.copyWith(errorMessage: paperOut.message),
    ],
  );
}
