import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:licoreria_system/core/error/app_error.dart';
import 'package:licoreria_system/features/printing/data/datasources/file_printer_data_source.dart';

import '../../../../support/fake_clock.dart';

/// The `FakePrinter` of ADR-0028.
void main() {
  late Directory directory;
  late FilePrinterDataSource printer;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('tickets');
    printer = FilePrinterDataSource(directory, now: () => tenAm);
  });

  tearDown(() => directory.delete(recursive: true));

  test('should offer itself as the one printer', () async {
    expect(await printer.installedPrinters(), [
      FilePrinterDataSource.printerName,
    ]);
  });

  test('should write the bytes as they are, and a readable copy', () async {
    // Arrange
    const bytes = [0x1B, 0x40, 0x48, 0x6F, 0x6C, 0x61, 0x0A, 0x1D, 0x56, 0x00];

    // Act
    await printer.send(FilePrinterDataSource.printerName, bytes);

    // Assert
    final files = directory.listSync().whereType<File>().toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    expect(files, hasLength(2));
    expect(files.first.path, endsWith('.bin'));
    expect(files.first.readAsBytesSync(), bytes);
    expect(files.last.readAsStringSync(), 'Hola\n');
  });

  test('should refuse a printer it is not', () {
    expect(
      () => printer.send('EPSON TM-T20', const [0x0A]),
      throwsA(isA<HardwareError>()),
    );
  });

  test('readable should drop every command and keep the text', () {
    // Arrange: init, drawer pulse, center, bold, text, feed, cut.
    const bytes = [
      0x1B, 0x40, 0x1B, 0x70, 0x00, 0x19, 0xFA, 0x1B, 0x61, 0x01, //
      0x1B, 0x45, 0x01, 0x41, 0x0A, 0x1B, 0x64, 0x04, 0x1D, 0x56, 0x00,
    ];

    // Act & Assert
    expect(FilePrinterDataSource.readable(bytes), 'A\n');
  });
}
