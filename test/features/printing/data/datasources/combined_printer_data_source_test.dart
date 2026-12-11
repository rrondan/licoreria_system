import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/features/printing/data/datasources/combined_printer_data_source.dart';
import 'package:licoreria_system/features/printing/data/datasources/file_printer_data_source.dart';
import 'package:licoreria_system/features/printing/data/datasources/printer_data_source.dart';
import 'package:mocktail/mocktail.dart';

class _MockPrinter extends Mock implements PrinterDataSource {}

/// The demo build on Windows: the file printer beside the real ones.
void main() {
  late _MockPrinter windows;
  late Directory directory;
  late CombinedPrinterDataSource printer;

  setUp(() async {
    windows = _MockPrinter();
    directory = await Directory.systemTemp.createTemp('tickets');
    printer = CombinedPrinterDataSource(
      windows,
      FilePrinterDataSource(directory),
    );
  });

  tearDown(() => directory.delete(recursive: true));

  test('should list the file printer first, then Windows\' own', () async {
    when(windows.installedPrinters).thenAnswer((_) async => ['EPSON']);
    expect(await printer.installedPrinters(), [
      FilePrinterDataSource.printerName,
      'EPSON',
    ]);
  });

  test('should send to the printer by its name', () async {
    // Arrange
    when(() => windows.send(any(), any())).thenAnswer((_) async {});

    // Act
    await printer.send('EPSON', const [1]);
    await printer.send(FilePrinterDataSource.printerName, const [0x41]);

    // Assert
    verify(() => windows.send('EPSON', const [1])).called(1);
    expect(directory.listSync(), hasLength(2));
  });
}
