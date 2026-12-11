import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/printing/constants/printing_strings.dart';
import 'package:licoreria_system/features/printing/presentation/bloc/printer_settings_bloc.dart';
import 'package:licoreria_system/features/printing/presentation/pages/printer_settings_page.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/widget_host.dart';

class _MockPrinterSettingsBloc
    extends MockBloc<PrinterSettingsEvent, PrinterSettingsState>
    implements PrinterSettingsBloc {}

/// Impresora — F10 steps 2 and 3.
void main() {
  late _MockPrinterSettingsBloc bloc;

  setUp(() => bloc = _MockPrinterSettingsBloc());

  Future<void> pump(WidgetTester tester, PrinterSettingsState state) {
    when(() => bloc.state).thenReturn(state);
    return pumpHosted(
      tester,
      BlocProvider<PrinterSettingsBloc>.value(
        value: bloc,
        child: const PrinterSettingsPageBody(),
      ),
    );
  }

  testWidgets('should mark the printer in use and offer the others', (
    tester,
  ) async {
    // Arrange
    await pump(
      tester,
      const PrinterSettingsState.ready(
        printers: ['EPSON', 'PDF'],
        selected: 'EPSON',
      ),
    );

    // Act
    await tester.tap(find.text(PrintingStrings.useThis));

    // Assert
    expect(find.text(PrintingStrings.inUse), findsOneWidget);
    verify(() => bloc.add(const PrinterSettingsEvent.printerSelected('PDF')))
        .called(1);
  });

  testWidgets('F10 step 3: "Imprimir prueba" prints on the one in use', (
    tester,
  ) async {
    // Arrange
    await pump(
      tester,
      const PrinterSettingsState.ready(printers: ['EPSON'], selected: 'EPSON'),
    );

    // Act
    await tester.tap(find.text(PrintingStrings.printTest));

    // Assert
    verify(() => bloc.add(const PrinterSettingsEvent.testPrintRequested()))
        .called(1);
  });

  testWidgets('with none picked, says the receipts wait, and offers no test', (
    tester,
  ) async {
    await pump(
      tester,
      const PrinterSettingsState.ready(printers: ['EPSON'], selected: null),
    );

    expect(find.text(PrintingStrings.noPrinterSelected), findsOneWidget);
    expect(find.text(PrintingStrings.printTest), findsNothing);
  });

  testWidgets('with no printer installed, says what to do', (tester) async {
    await pump(
      tester,
      const PrinterSettingsState.ready(printers: [], selected: null),
    );

    expect(find.text(PrintingStrings.noInstalledPrinters), findsOneWidget);
  });

  testWidgets('BR-91: a refused test page says why', (tester) async {
    await pump(
      tester,
      const PrinterSettingsState.ready(
        printers: ['EPSON'],
        selected: 'EPSON',
        errorMessage: PrintingStrings.paperOut,
      ),
    );

    expect(find.text(PrintingStrings.paperOut), findsOneWidget);
  });
}
