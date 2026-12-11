import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/core/utils/result.dart';
import 'package:licoreria_system/features/printing/domain/usecases/print_test_page_usecase.dart';
import 'package:licoreria_system/features/printing/domain/usecases/select_printer_usecase.dart';
import 'package:licoreria_system/features/printing/presentation/bloc/printer_settings_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/printing_mocks.dart';
import '../../../../support/user_fixtures.dart';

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

  PrinterSettingsBloc build() {
    final admin = signedInAdmin();
    return PrinterSettingsBloc(
      printer,
      SelectPrinterUseCase(printer, admin),
      PrintTestPageUseCase(printer, admin),
    );
  }

  blocTest<PrinterSettingsBloc, PrinterSettingsState>(
    'a choice that cannot be read still lists the printers, and says why',
    build: build,
    setUp: () {
      when(printer.installedPrinters)
          .thenAnswer((_) async => const Success(['EPSON']));
      when(printer.selectedPrinter).thenAnswer(
        (_) async => const Error(
          AppError.persistence(message: 'no', code: null, context: null),
        ),
      );
    },
    act: (bloc) => bloc.add(const PrinterSettingsEvent.opened()),
    expect: () => [
      const PrinterSettingsState.ready(
        printers: ['EPSON'],
        selected: null,
        errorMessage: 'no',
      ),
    ],
  );

  test('another printer picked during a test print stays picked', () async {
    // Arrange
    final printing = Completer<Result<void, AppError>>();
    when(printer.installedPrinters)
        .thenAnswer((_) async => const Success(['EPSON', 'PDF']));
    when(printer.selectedPrinter)
        .thenAnswer((_) async => const Success('EPSON'));
    when(printer.printTestPage).thenAnswer((_) => printing.future);
    when(() => printer.selectPrinter(any()))
        .thenAnswer((_) async => const Success(null));
    final bloc = build()..add(const PrinterSettingsEvent.opened());
    addTearDown(bloc.close);
    await pumpEventQueue();

    // Act
    bloc.add(const PrinterSettingsEvent.testPrintRequested());
    await pumpEventQueue();
    bloc.add(const PrinterSettingsEvent.printerSelected('PDF'));
    await pumpEventQueue();
    expect((bloc.state as PrinterSettingsReady).isPrinting, isTrue);
    printing.complete(const Success(null));
    await pumpEventQueue();

    // Assert: in use is the new one; the test went to the old one.
    expect(
      bloc.state,
      ready.copyWith(selected: 'PDF', notice: 'Prueba enviada a EPSON.'),
    );
  });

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
